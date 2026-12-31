#Requires -Version 7.2
[CmdletBinding()]
param([ValidateRange(1,65535)][int]$Port=43892,[switch]$Apply)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/ElevationBlock.ps1"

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
$resume=$false
try {
 $null=$socket.ConnectAsync([uri]"ws://127.0.0.1:$Port/debugger",$deadline.Token).GetAwaiter().GetResult()
 $null=Invoke-Debugger @{event='client.config.set';acknowledgeDeferred=$true}
 $resume=!(Invoke-Debugger @{event='cpu.status'}).stepping
 if($resume){
  $null=Invoke-Debugger @{event='cpu.stepping'}
  Start-Sleep -Milliseconds 120
 }
 Assert-ExaBuild
 $original=Read-ExaBytes 0x08813574 176
 $block=New-ExaBlock $original
 if((Get-ExaDigest (Read-ExaBytes 0x08812474 268)) -ne 'd5b80325dc2ebb5c511efc32e0b369b6679badbff4214e15bc3004af406a13d7'){throw 'Unexpected allocation path'}
 if($Apply){
  $wasRunning=$resume
  $resume=$false
  Set-ExaBlock $original $block
  $resume=$wasRunning
  Write-Output 'Applied and verified in RAM. Fully exit PPSSPP to reset. Do not save a state while patched.'
 } else {
  Write-Output 'Supported Japanese build. No changes made. Use -Apply for this offline session.'
 }
} finally {
 try {
  if($resume){$null=Invoke-Debugger @{event='cpu.resume'}}
 } finally {$socket.Dispose();$deadline.Dispose()}
}
