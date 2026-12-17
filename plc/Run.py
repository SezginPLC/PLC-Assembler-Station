# CODESYS ScriptEngine / IronPython. Local simulation only.
import os, traceback
from System import Array, Byte
from System.Net.Sockets import TcpClient
from System.Diagnostics import Stopwatch

root = os.path.dirname(__file__)
def local(name): return os.path.join(root,name)
def note(text):
    with open(local('trace.csv'),'a') as f:
        f.write(str(text)+'\n')

def receive(n):
    data = Array.CreateInstance(Byte,n)
    pos = 0
    while pos < n:
        size = stream.Read(data,pos,n-pos)
        if size == 0: raise IOError('Connection closed')
        pos += size
    return list(data)

transaction = 0
def request(pdu):
    global transaction
    transaction = (transaction+1) % 65536
    prefix = [transaction>>8,transaction&255,0,0]
    msg = Array[Byte](prefix+[0,len(pdu)+1,1]+pdu)
    stream.Write(msg,0,len(msg))
    header = receive(7)
    if header[:4]!=prefix or header[4]!=0 or header[6]!=1 or not 2<=header[5]<=254:
        raise IOError('Invalid MBAP')
    reply = receive(header[5]-1)
    if reply[0]!=pdu[0]: raise IOError(str(reply))
    if pdu[0]==2:
        if len(reply)!=4 or reply[1]!=2: raise IOError('Bad inputs')
        return int(reply[2])+256*int(reply[3])
    if reply!=pdu[:5]: raise IOError('Bad write acknowledgement')

def outputs(value):
    request([15,0,0,0,12,2,value&255,(value>>8)&15])

def number(text):
    fields = str(text).replace('_','').split('#')
    if len(fields)>1 and fields[-2] in ('16','2','8'):
        return int(fields[-1],int(fields[-2]))
    return int(fields[-1])

def cycle():
    outputs(0)
    clock = Stopwatch.StartNew()
    first = True
    last = None
    while clock.ElapsedMilliseconds < 240000 and not os.path.exists(local('STOP')):
        inputs = request([2,0,0,0,16])
        if not inputs & 32768:
            if not first: break
            system.delay(100)
            continue
        sim.set_prepared_value('PLC_PRG.sensors','WORD#'+str(inputs))
        sim.set_prepared_value('PLC_PRG.demoStart','TRUE' if first else 'FALSE')
        sim.write_prepared_values()
        system.delay(45)
        value = number(sim.read_value('PLC_PRG.packet'))
        phase = (value>>12)&255
        count = value>>20
        commands = value&4095
        outputs(commands)
        if last is None or last[3]!=count: request([6,0,0,count>>8,count&255])
        current = (inputs,phase,commands,count)
        if current!=last: note('%d,%04X,%d,%03X,%d'%((clock.ElapsedMilliseconds,)+current))
        last = current
        first = False
        if phase==200 or count>=3: break

open(local('trace.csv'),'w').close()
note('ms,inputs_hex,phase,coils_hex,parts')
try:
    p=projects.open(local('Montaj.project'))
    try:
        app=p.find('Application',True)[0]
        p.active_application=app
        dev=p.find('Device',True)[0]
        dev.set_simulation_mode(True)
        app.rebuild()
        if not dev.get_simulation_mode(): raise Exception('Simulation required')
        sim=online.create_online_application(app)
        sim.login(OnlineChangeOption.Never,False)
        try:
            sim.start()
            system.delay(350)
            client=TcpClient('127.0.0.1',502)
            client.NoDelay=True
            stream=client.GetStream()
            stream.ReadTimeout=1500
            stream.WriteTimeout=1500
            try: cycle()
            finally:
                try: outputs(0)
                finally: client.Close()
        finally:
            try: sim.stop()
            finally: sim.logout()
    finally: p.close()
except:
    note(traceback.format_exc())
