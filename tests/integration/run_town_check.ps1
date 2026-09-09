param([Parameter(Mandatory = $true)][string]$GodotBin)
$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$logDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ('brother-chaos-town-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $logDirectory | Out-Null
$hostProcess = $null
$clientProcess = $null
try {
    $hostLog = Join-Path $logDirectory 'host.log'
    $hostError = Join-Path $logDirectory 'host.err'
    $clientLog = Join-Path $logDirectory 'client.log'
    $clientError = Join-Path $logDirectory 'client.err'
    $hostProcess = Start-Process -FilePath $GodotBin -ArgumentList "--headless --path `"$projectRoot`" res://prototype/rooms/level1_vertical_slice.tscn -- --host --port=0 --level1-smoke --quit-after=20" -WindowStyle Hidden -PassThru -RedirectStandardOutput $hostLog -RedirectStandardError $hostError
    $port = $null
    for ($attempt = 0; $attempt -lt 50; $attempt++) {
        Start-Sleep -Milliseconds 100
        $hostText = Get-Content -LiteralPath $hostLog -Raw
        if ($hostText -match 'Host started: port=(\d+)') { $port = $Matches[1]; break }
        if ($hostProcess.HasExited) { throw 'Host exited before opening a port.' }
    }
    if (-not $port) { throw 'Host did not open a port within five seconds.' }
    $clientProcess = Start-Process -FilePath $GodotBin -ArgumentList "--headless --path `"$projectRoot`" res://prototype/rooms/level1_vertical_slice.tscn -- --join=127.0.0.1 --port=$port --quit-after=19" -WindowStyle Hidden -PassThru -RedirectStandardOutput $clientLog -RedirectStandardError $clientError
    if (-not $hostProcess.WaitForExit(25000)) { throw 'Host timed out.' }
    if (-not $clientProcess.WaitForExit(5000)) { throw 'Client timed out.' }
    foreach ($logFile in @($hostLog, $clientLog)) {
        $content = Get-Content -LiteralPath $logFile -Raw
        foreach ($marker in @('Checkpoint reached: after_mama', 'Checkpoint reached: pre_jabba', 'Encounter completed: fast', 'Encounter completed: tank', 'Encounter completed: mixed', 'Encounter completed: ranged', 'Encounter completed: mixed_ranged', 'LEVEL 1 PROTOTYPE COMPLETE', 'Movement receiver ready')) {
            if (-not $content.Contains($marker)) { throw "Missing '$marker' in $logFile" }
        }
    }
    foreach ($errorFile in @($hostError, $clientError)) {
        $content = Get-Content -LiteralPath $errorFile -Raw
        if ($content -match 'ERROR:') { throw "Runtime errors in $errorFile" }
    }
    Write-Output 'PASS: both peers acknowledged movement readiness and converged through town encounters, checkpoints and completion.'
} finally {
    foreach ($ownedProcess in @($hostProcess, $clientProcess)) {
        if ($null -ne $ownedProcess -and -not $ownedProcess.HasExited) { Stop-Process -Id $ownedProcess.Id }
    }
    Write-Output "Logs retained: $logDirectory"
}
