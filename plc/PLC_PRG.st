PROGRAM PLC_PRG
VAR
    sensors : WORD;
    demoStart : BOOL;
    phase : UINT;
    previous : UINT;
    faultAt : UINT;
    parts : UINT;
    coils : WORD;
    packet : UDINT;
    startEdge : R_TRIG;
    resetEdge : R_TRIG;
    dwell : TON;
    timeout : TON;
    changed : BOOL;
    movingX, movingZ, detected, lidHere, lidFixed, lidLimit : BOOL;
    baseHere, baseFixed, baseLimit, leaving, permit : BOOL;
END_VAR

// Factory I/O discrete inputs, zero based
movingX := sensors.0;
movingZ := sensors.1;
detected := sensors.2;
lidHere := sensors.3;
lidFixed := sensors.4;
lidLimit := sensors.5;
baseHere := sensors.6;
baseFixed := sensors.7;
baseLimit := sensors.8;
leaving := sensors.9;
permit := sensors.12 AND sensors.13 AND sensors.15;
startEdge(CLK := sensors.10 OR demoStart);
resetEdge(CLK := sensors.11);
changed := phase <> previous;
previous := phase;
dwell(IN := NOT changed, PT := T#450ms);
timeout(IN := NOT changed AND phase > 0 AND phase < 200, PT := T#15s);

IF NOT sensors.15 OR resetEdge.Q THEN
    phase := 0;
    parts := 0;
    faultAt := 0;
ELSIF NOT permit THEN
    IF phase <> 0 AND phase <> 200 THEN faultAt := phase; phase := 200; END_IF;
ELSIF timeout.Q THEN
    faultAt := phase;
    phase := 200;
ELSE
    CASE phase OF
        0: IF startEdge.Q THEN phase := 5; END_IF;
        5: IF dwell.Q AND lidLimit AND baseLimit THEN phase := 10; END_IF;
        10: IF lidHere AND baseHere THEN phase := 15; END_IF;
        15: IF dwell.Q THEN phase := 20; END_IF;
        20: IF lidFixed AND baseFixed AND dwell.Q THEN phase := 30; END_IF;
        30: IF dwell.Q AND NOT movingZ AND detected THEN phase := 35; END_IF;
        35: IF dwell.Q THEN phase := 40; END_IF;
        40: IF dwell.Q AND NOT lidFixed THEN phase := 45; END_IF;
        45: IF dwell.Q AND NOT movingZ AND detected THEN phase := 50; END_IF;
        50: IF dwell.Q AND NOT movingX AND detected THEN phase := 60; END_IF;
        60: IF dwell.Q AND NOT movingZ AND detected THEN phase := 65; END_IF;
        65: IF dwell.Q THEN phase := 70; END_IF;
        70: IF dwell.Q AND NOT movingZ THEN phase := 75; END_IF;
        75: IF dwell.Q AND NOT movingX AND NOT baseFixed THEN phase := 80; END_IF;
        80: IF dwell.Q AND baseLimit THEN phase := 90; END_IF;
        90: IF leaving THEN phase := 95; END_IF;
        95: IF NOT leaving THEN
                parts := (parts + 1) MOD 10000;
                phase := 5;
            END_IF;
        200: ; // Latched fault, reset required
        ELSE faultAt := phase; phase := 200;
    END_CASE;
END_IF;

coils := 0;
IF phase > 0 AND phase < 200 THEN
    coils.0 := phase >= 50 AND phase <= 70;
    coils.1 := (phase >= 30 AND phase <= 40) OR phase = 60 OR phase = 65;
    coils.2 := phase >= 35 AND phase <= 60;
    coils.3 := (phase = 10 AND NOT lidHere) OR phase = 15;
    coils.4 := phase >= 20 AND phase <= 35;
    coils.6 := (phase = 10 AND NOT baseHere) OR phase = 15 OR phase >= 90;
    coils.7 := phase >= 20 AND phase <= 70;
    coils.8 := phase >= 80;
    coils.9 := TRUE;
END_IF;
coils.10 := phase = 200;
coils.11 := phase = 0 OR phase = 200;
// One coherent snapshot for the local simulation link
packet := WORD_TO_UDINT(coils) OR SHL(UINT_TO_UDINT(phase),12) OR SHL(UINT_TO_UDINT(parts MOD 4096),20);
