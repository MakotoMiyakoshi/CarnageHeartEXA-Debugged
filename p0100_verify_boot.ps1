param(
    [Parameter(Mandatory)][string]$Emulator,
    [Parameter(Mandatory)][string]$Iso,
    [ValidateRange(1024,65535)][int]$Port = 43893
)
$ErrorActionPreference='Stop'
$socket=[Net.WebSockets.ClientWebSocket]::new()
$socket.Options.AddSubProtocol('debugger.ppsspp.org')
$deadline=[Threading.CancellationTokenSource]::new(15000)
function Invoke-Debugger([hashtable]$Request) {
 $Request.ticket=[guid]::NewGuid().ToString('N')
 $bytes=[Text.Encoding]::UTF8.GetBytes(($Request|ConvertTo-Json -Compress))
 $null=$socket.SendAsync([ArraySegment[byte]]::new($bytes),[Net.WebSockets.WebSocketMessageType]::Text,$true,$deadline.Token).GetAwaiter().GetResult()
 $buffer=[byte[]]::new(65536)
 do {
  $message=[IO.MemoryStream]::new()
  try {
   do {
    $packet=$socket.ReceiveAsync([ArraySegment[byte]]::new($buffer),$deadline.Token).GetAwaiter().GetResult()
    if($packet.MessageType -eq 'Close'){throw 'Debugger disconnected'}
    $message.Write($buffer,0,$packet.Count)
   } until($packet.EndOfMessage)
   $reply=ConvertFrom-Json ([Text.Encoding]::UTF8.GetString($message.ToArray()))
  } finally {$message.Dispose()}
 } until ($reply.ticket -eq $Request.ticket)
 if($reply.event -eq 'error'){throw ($reply|ConvertTo-Json -Compress)}
 $reply
}
$expectedIso = 'F1C32A6AC0243E2043C4B0A5EC2E8D3234A90D24F2FC05BCCB5DA8CAAF847289'
$expectedEmulator = 'E03EDB69F2863DBE2327372169E09C04ACC79AAFB684BD41B027D7B3A71FBB05'
$Emulator = (Resolve-Path -LiteralPath $Emulator).Path
$Iso = (Resolve-Path -LiteralPath $Iso).Path
if ((Get-FileHash -LiteralPath $Iso).Hash -ne $expectedIso) { throw 'Unexpected ISO SHA-256' }
if ((Get-FileHash -LiteralPath $Emulator).Hash -ne $expectedEmulator) { throw 'Unexpected emulator SHA-256' }
$output = Join-Path (Split-Path $PSScriptRoot -Parent) 'p0100_verify_boot'
$null = New-Item -Path $output -ItemType Directory -Force
$resultFile = Join-Path $output 'boot.json'
if (Test-Path -LiteralPath $resultFile) { Remove-Item -LiteralPath $resultFile }
$privateRun = Join-Path ([IO.Path]::GetTempPath()) ('chexa-boot-' + [guid]::NewGuid().ToString('N'))
$null = New-Item -Path $privateRun -ItemType Directory
$process = $null
try {
    Copy-Item -LiteralPath $Emulator -Destination $privateRun
    Copy-Item -LiteralPath (Join-Path (Split-Path $Emulator -Parent) 'assets') -Destination $privateRun -Recurse
    $exeCopy = Join-Path $privateRun (Split-Path $Emulator -Leaf)
    $args = @('--windowed', "--debugger=$Port", ('"' + $Iso + '"'))
    $process = Start-Process -FilePath $exeCopy -WorkingDirectory $privateRun -ArgumentList $args -WindowStyle Hidden -PassThru
    Start-Sleep -Seconds 4
    $null = $socket.ConnectAsync([uri]"ws://127.0.0.1:$Port/debugger",$deadline.Token).GetAwaiter().GetResult()
    $version = Invoke-Debugger @{event='version'}
    $status = Invoke-Debugger @{event='game.status'}
    $cpu = Invoke-Debugger @{event='cpu.status'}
    if ($version.pid -ne $process.Id -or $version.version -ne 'v2.0.2' -or
        $status.game.id -ne 'ULJM05698' -or $status.game.version -ne '1.01' -or
        $status.paused -or $cpu.ticks -le 0) {
        throw 'The expected emulator and running game were not confirmed'
    }
    [ordered]@{
        emulator_version = $version.version
        emulator_sha256 = $expectedEmulator.ToLowerInvariant()
        iso_sha256 = $expectedIso.ToLowerInvariant()
        game_id = $status.game.id
        game_version = $status.game.version
        cpu_executing = $true
    } | ConvertTo-Json | Set-Content -LiteralPath $resultFile -Encoding utf8
} finally {
    $socket.Dispose()
    $deadline.Dispose()
    if ($process -and -not $process.HasExited) {
        $null = $process.CloseMainWindow()
        if (-not $process.WaitForExit(2000)) { Stop-Process -Id $process.Id }
    }
}

