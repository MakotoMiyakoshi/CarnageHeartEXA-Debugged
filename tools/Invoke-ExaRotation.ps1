#Requires -Version 7.2
[CmdletBinding()]
param([ValidateRange(1,65535)][int]$Port=43892,[switch]$Apply,[switch]$Bundle,[ValidateSet('Cone','Heading','Both')][string]$Variant='Both')
$ErrorActionPreference='Stop'
# PowerShell 7. The caller supplies a paused, isolated PPSSPP debugger.
function Read-ExaBytes([int]$Address,[int]$Length){
 $r=Invoke-Debugger @{event='memory.read';address=$Address;size=$Length}
 $data=[Convert]::FromBase64String($r.base64)
 if($data.Length -ne $Length){throw 'Short read'}
 return ,$data
}
function Get-ExaDigest([byte[]]$Data){
 [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($Data))
}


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
 $game=(Invoke-Debugger @{event='game.status'}).game
 if($game.id -ne 'ULJM05698' -or $game.version -ne '1.01'){throw 'Unsupported game'}
 $status=Invoke-Debugger @{event='cpu.status'}
 if(!$status.stepping){throw 'Pause the CPU in the debugger first'}
 $start=0x088503fc
 $src=Read-ExaBytes $start 1496
 if((Get-ExaDigest $src) -ne '06035cd7b40e0a3ee97f130cdd3d2a47100a497768719010c1c49ded4e452806'){throw 'Rotation mismatch or already installed'}
 if((Get-ExaDigest (Read-ExaBytes 0x0883d558 124)) -ne '38e1838ba81f66243eb27debbeeaa176ff1536d4b39a534bd82bab6a3732ed90'){throw 'Getter mismatch'}
 if((Get-ExaDigest (Read-ExaBytes 0x0881efe4 176)) -ne '573374405b741b92289ba72f37ace3eee6a862aac603890fe71e71c57340e172'){throw 'Aim mismatch'}
 $buf=$src.Clone()
 function Set-Words([int]$at,[int[]]$words){
  [Buffer]::BlockCopy($words,0,$buf,($at-0x3fc),($words.Length*4))
 }
 function Get-Word($at){[BitConverter]::ToInt32($src,($at-0x3fc))}
 if($Variant -ne 'Heading'){
  # Battle handle in v0. Use lock unless negative, then fall back to attack.
  Set-Words 0x4b4 @(
   0x00402025
   0x8e859f74
   0x04a20001
   0x8e859f78
   (Get-Word 0x4c0)
   (Get-Word 0x4c4)
   (Get-Word 0x4c8)
   (Get-Word 0x4cc)
   (Get-Word 0x4d4)
   (Get-Word 0x4dc)
   0
  )
 }
 if($Variant -ne 'Cone'){
  # s7 initially references the ordinary aim cache. Skip for fire-driven
  # turns, disabled Auto Rotate, missing lock or no conflicting attack.
  $w=@(
   0x3417af60
   0x0217b821
   0x16600010
   0x8e88b118
   0x1515000e
   0x8e869f74
   0x04c0000c
   0x8e899f78
   0x0520000a
   0x02002025
   0x11260008
   0x27a50040
   0x2407ffff
   0x34080000
   0x44806000
   (0x0c000000 -bor (0x0881efe4 -shr 2))
   0
   0x54400001
   0x27b70040
   # Copy 16 words of the original body transform onto the stack.
   0x26050030
   0x03a03025
   0x27a70040
   0x8ca80000
   0x24c60004
   0x24a50004
   0x14c7fffc
   0xacc8fffc
   0x26050030
   (Get-Word 0x5d4)
   0
   0
   0
   0
  )
  if($w.Count -ne 33){throw 'Length'}
  Set-Words 0x56c $w
  Set-Words 0x654 @(0x02e02825,(Get-Word 0x658),0)
 }
 $expected=@{
  Both='E640E52525AC722CDF78B459A3191952A0A4A9E7A40E6175FB79C995F7532E51'
  Heading='1FA96FB39F12AAC091E6B85873821AA4312D6B734C624F0C65BEBD10D7BEF8F6'
  Cone='F9679A2266D73D0DD725EB17FE5C02A13DF40A691123179EE452EF95F7708290'
 }
 if((Get-ExaDigest $buf) -ne $expected[$Variant]){throw 'Generated block mismatch'}
 $cpu=Invoke-Debugger @{event='cpu.status'}
 if(!$cpu.stepping -or !$cpu.pc -or ($cpu.pc -ge $start -and $cpu.pc -lt ($start+1496))){throw 'Unsafe CPU state'}
 if($Bundle){
  if($Variant -ne 'Both'){throw 'Partial variants are for diagnosis only'}
  & "$PSScriptRoot/Invoke-ExaCombined.ps1" -Port $Port
 }
 if(!$Apply){'Compatible. No change.';return}
 function Write-Range([byte[]]$image){
  $bytes=[byte[]]$image[184..611]
  $null=Invoke-Debugger @{event='memory.write';address=0x088504b4;base64=[Convert]::ToBase64String($bytes)}
  if((Get-ExaDigest (Read-ExaBytes $start 1496)) -ne (Get-ExaDigest $image)){throw 'Readback failed'}
 }
 try {
  Write-Range $buf
  if($Bundle){& "$PSScriptRoot/Invoke-ExaCombined.ps1" -Port $Port -Apply}
 } catch {
  try {Write-Range $src} catch {throw 'Rollback failed. Exit without saving.'}
  throw
 }
 "Verified $Variant $(Get-ExaDigest $buf)"
} finally {$socket.Dispose();$deadline.Dispose()}
