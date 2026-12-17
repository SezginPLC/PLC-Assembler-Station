param([string]$Codesys = 'Z:\Program Files\CODESYS 3.5.22.40\CODESYS\Common\CODESYS.exe',
      [string]$Profile = 'CODESYS V3.5 SP22 Patch 4')
$ErrorActionPreference = 'Stop'
if (!(Test-Path -LiteralPath $Codesys)) {
    $Codesys = Join-Path $env:ProgramFiles 'CODESYS 3.5.22.40\CODESYS\Common\CODESYS.exe'
}
if (!(Test-Path -LiteralPath $Codesys)) { throw 'Provide the installed CODESYS.exe path with -Codesys.' }
$listener = @(Get-NetTCPConnection -State Listen -LocalPort 502 -ErrorAction SilentlyContinue)
if ($listener.Count -ne 1 -or (Get-Process -Id $listener[0].OwningProcess).ProcessName -ne 'Factory IO') {
    throw 'Start the Modbus TCP/IP Server in Factory IO on port 502.'
}
$runDir = Join-Path $env:TEMP ('Assembler-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $runDir | Out-Null
Copy-Item -LiteralPath "$PSScriptRoot\plc\Montaj.project","$PSScriptRoot\plc\Run.py" -Destination $runDir
Write-Host "Trace: $runDir\trace.csv"
$cmdArgs = '--profile="' + $Profile + '" --noUI --runscript="' + $runDir + '\Run.py"'
$proc = Start-Process -FilePath $Codesys -ArgumentList $cmdArgs -WindowStyle Hidden -PassThru -RedirectStandardError "$runDir\build.log" -RedirectStandardOutput "$runDir\output.log"
$proc.WaitForExit()
if (!(Test-Path "$runDir\trace.csv")) { throw "Check $runDir\build.log" }
$last = Get-Content "$runDir\trace.csv" -Tail 1
if ($proc.ExitCode -ne 0 -or $last -notmatch ',5,200,3$') { throw "Incomplete run. See $runDir\trace.csv" }
Write-Host '3 cycles completed.'
