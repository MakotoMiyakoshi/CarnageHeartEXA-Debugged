param(
    [Parameter(Mandatory)][string]$OutputDirectory,
    [Parameter(Mandatory)][ValidatePattern('^[a-z0-9]+$')][string]$Trial,
    [string[]]$Buttons = @(),
    [ValidateRange(1,65535)][int]$Port = 43892,
    [ValidateRange(1,1000)][int]$CaptureSteps = 44,
    [ValidateRange(0,999)][int]$RamFirst = 15
)
$ErrorActionPreference='Stop'
if ($RamFirst -ge $CaptureSteps) { throw 'Capture must contain at least one memory sample' }
$null = New-Item -Path $OutputDirectory -ItemType Directory -Force
if (Get-ChildItem -LiteralPath $OutputDirectory -File -Filter "$Trial-*.bin") {
    throw "Choose a fresh output directory or trial identifier for $Trial"
}
$Frames = 6
$SettleMs = 400
$socket=[Net.WebSockets.ClientWebSocket]::new()
$socket.Options.AddSubProtocol('debugger.ppsspp.org')
$deadline=[Threading.CancellationTokenSource]::new(150000)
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
try {
 $null=$socket.ConnectAsync([uri]"ws://127.0.0.1:$Port/debugger",$deadline.Token).GetAwaiter().GetResult()
 $null=Invoke-Debugger @{event='client.config.set';acknowledgeDeferred=$true}
 if($Buttons.Count -and (Invoke-Debugger @{event='cpu.status'}).stepping){
  $null=Invoke-Debugger @{event='cpu.resume'}
  Start-Sleep -Milliseconds 100
 }
 foreach($button in $Buttons){
  $null=Invoke-Debugger @{event='input.buttons.press';button=$button;duration=$Frames}
  Start-Sleep -Milliseconds $SettleMs
 }
 if(-not (Invoke-Debugger @{event='cpu.status'}).stepping){
  $null=Invoke-Debugger @{event='cpu.stepping'}
  Start-Sleep -Milliseconds 100
 }
 for($i=0;$i -lt $CaptureSteps;$i++){
  $before=Invoke-Debugger @{event='cpu.status'}
  $null=Invoke-Debugger @{event='cpu.runUntilTime';relativeUs=16667}
  $until=[DateTime]::UtcNow.AddSeconds(2)
  do {Start-Sleep -Milliseconds 25; $after=Invoke-Debugger @{event='cpu.status'}}
  until(($after.stepping -and $after.us -gt $before.us) -or [DateTime]::UtcNow -ge $until)
  if(-not $after.stepping -or $after.us -le $before.us){
    throw "Frame step failed (before $($before.us), after $($after.us), stepping $($after.stepping))"
  }
  if($i -ge $RamFirst){
   $mount=Invoke-Debugger @{event='memory.read';address=0x09669b00;size=0x200}
   [IO.File]::WriteAllBytes((Join-Path $OutputDirectory ("$Trial-mount-$i.bin")),[Convert]::FromBase64String($mount.base64))
   $ram=Invoke-Debugger @{event='memory.read';address=0x094e0000;size=0x00020000}
   $bytes=[Convert]::FromBase64String($ram.base64)
   if($bytes.Length -ne 0x00020000){throw 'Incomplete memory sample'}
   [IO.File]::WriteAllBytes((Join-Path $OutputDirectory ("$Trial-ram-$i.bin")),$bytes)
  }
  [pscustomobject]@{frame=$i;emulatedUs=$after.us}|ConvertTo-Json -Compress
 }
} finally {$socket.Dispose();$deadline.Dispose()}











