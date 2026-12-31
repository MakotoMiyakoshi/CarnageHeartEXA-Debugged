param([Parameter(Mandatory)][ValidatePattern("^[a-zA-Z0-9]+$")][string]$Trial,[Parameter(Mandatory)][int]$Node,[Parameter(Mandatory)][string]$OutputDirectory,[ValidateRange(1,120)][int]$Steps=15,[ValidateSet(24500,33000)][int]$Interval=24500,[int]$Port=43892,[switch]$Test)
$ErrorActionPreference='Stop'
$out=$OutputDirectory
$null=New-Item -ItemType Directory -Force -Path $out
if(Test-Path "$out\$Trial.json"){throw "Used trial"}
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
 if(-not (Invoke-Debugger @{event='cpu.status'}).stepping){
  $null=Invoke-Debugger @{event='cpu.stepping'}
  Start-Sleep -Milliseconds 100
 }
 function Read-Range($at,$size){
  $r=Invoke-Debugger @{event='memory.read';address=$at;size=$size}
  return ,([Convert]::FromBase64String($r.base64))
 }
 function Get-Digest {
  [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData((Read-Range 0x08813574 176)))
 }
 function Read-Vector($bytes,$offset){
  foreach($k in 0,4,8){[BitConverter]::ToSingle($bytes,($offset+$k))}
 }
 $expected="D807B6D03CC207A14523D561BC7FF7B774E0E9D5969584D7817A1F16EBEB49AF"
 $actual=Get-Digest
 if($actual -ne $expected){throw "Build guard $actual"}

. "$PSScriptRoot/ElevationBlock.ps1"
 Assert-ExaBuild
 $original=Read-ExaBytes 0x08813574 176
 $new=New-ExaBlock $original
 $log=@()
 try {
  if($Test){Set-ExaBlock $original $new}
  for($i=0;$i -lt 240;$i++){
   $before=Invoke-Debugger @{event='cpu.status'}
   $null=Invoke-Debugger @{event='cpu.runUntilTime';relativeUs=$Interval}
   $until=[datetime]::UtcNow.AddMilliseconds(600)
   do{Start-Sleep -Milliseconds 23;$after=Invoke-Debugger @{event='cpu.status'}}until($after.stepping -or [datetime]::UtcNow -gt $until)
   if(-not $after.stepping -or $after.us -le $before.us){throw 'step error'}
   $bytes=Read-Range $Node 1856
   if([BitConverter]::ToUInt32($bytes,8) -eq 1 -and [BitConverter]::ToUInt32($bytes,0x1b4) -eq 0){
    $log+=[pscustomobject]@{us=$after.us;other=@(foreach($index in 1..3){$offset=464*$index;[pscustomobject]@{active=[BitConverter]::ToUInt32($bytes,($offset+8));axis=@(Read-Vector $bytes ($offset+0x50));owner=[BitConverter]::ToUInt32($bytes,($offset+0x1b4));age=[BitConverter]::ToSingle($bytes,($offset+0x1a4));bits=[Convert]::ToHexString($bytes[($offset+0x10)..($offset+0x2f)]+$bytes[($offset+0xb0)..($offset+0xbf)])}});bits=[Convert]::ToHexString($bytes[0x10..0x2f]+$bytes[0xb0..0xbf]);age=[BitConverter]::ToSingle($bytes,0x1a4);axis=@(Read-Vector $bytes 0x50);v=@(Read-Vector $bytes 0xb0);p=@(Read-Vector $bytes 0x10);q=@(Read-Vector $bytes 0x20)}
    if($log[-1].age -ge $Steps/30-0.0001){break}
   }
  }
 } finally {
  if($Test){
   if(-not (Invoke-Debugger @{event='cpu.status'}).stepping){$null=Invoke-Debugger @{event='cpu.stepping'};Start-Sleep -Milliseconds 100}
   Set-ExaBlock $new $original
   if((Get-Digest) -ne $expected){throw 'restore failed'}
  }
 }
 if(!$log.Count){throw "No shot"}
 [pscustomobject]@{test=$Test.IsPresent;rows=$log}|ConvertTo-Json -Depth 8|Set-Content "$out\$Trial.json"
 Write-Output "Captured $Trial"
} finally {$socket.Dispose();$deadline.Dispose()}
