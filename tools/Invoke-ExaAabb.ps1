#Requires -Version 7.2
[CmdletBinding()]
param([ValidateRange(1,65535)][int]$Port=43892,[switch]$Apply,[switch]$IncludeElevation)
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
 $start=0x0883f7f8
 $site=0x0883f8cc
 $original=Read-ExaBytes $start 448
 if((Get-ExaDigest $original) -ne 'd6175a6a15af65816a459ee216e4b1228af1a97e608c14b0bbf228ee2a784009'){throw 'Outline mismatch or already patched'}
 if((Get-ExaDigest (Read-ExaBytes 0x08b0d32c 176)) -ne 'f4b9d9fd131baf55932a4f1890d825e23e55de1f5963cab70052df2d6c785016'){throw 'Transform mismatch'}

 # Transpose only the scaled 3x3 basis of the temporary matrix on the stack.
 # Generate lw t0/t1 and sw t1/t0 for each off-diagonal pair.
 $words=foreach($pair in @(@(4,16),@(8,32),@(24,36))){
  0x8fa80000 -bor $pair[0]
  0x8fa90000 -bor $pair[1]
  0xafa90000 -bor $pair[0]
  0xafa80000 -bor $pair[1]
 }
 # First valid part goes directly to the result, later parts to scratch.
 # Use original local calls from the verified image. Preserve delay slots.
 $words+=@(
  0x02a02025
  0x0274200a
  0x02e02825
  [BitConverter]::ToInt32($original,(0x0883f8d4-$start))
  0x03a03025
  0x12800004
  0x02602025
  0x02602825
  [BitConverter]::ToInt32($original,(0x0883f91c-$start))
  0x02a03025
 )
 if($words.Count -ne 22){throw 'Wrong length'}
 $block=[byte[]]::new(88)
 [Buffer]::BlockCopy([int[]]$words,0,$block,0,88)
 if((Get-ExaDigest $block) -ne 'ee8c6ee92356b2781314619b504719e62192a77561da935710e3b4c0ffbcd183'){throw 'Patch digest mismatch'}
 $before=[byte[]]$original[($site-$start)..($site-$start+87)]
 function Write-Verified([byte[]]$data){
  $null=Invoke-Debugger @{event='memory.write';address=$site;base64=[Convert]::ToBase64String($data)}
  if((Get-ExaDigest (Read-ExaBytes $site 88)) -ne (Get-ExaDigest $data)){throw 'Readback failed'}
 }
 $cpu=Invoke-Debugger @{event='cpu.status'}
 if(!$cpu.stepping -or !$cpu.pc -or ($cpu.pc -ge $start -and $cpu.pc -lt ($start+448)) -or
    ($cpu.pc -ge 0x08b0d2e0 -and $cpu.pc -lt 0x08b0d3dc)){throw 'Unsafe CPU state'}
 if($IncludeElevation){
  . "$PSScriptRoot/ElevationBlock.ps1"
  Assert-ExaBuild
  $velocity=Read-ExaBytes 0x08813574 176
  $patchedVelocity=New-ExaBlock $velocity
  if((Get-ExaDigest (Read-ExaBytes 0x08812474 268)) -ne 'd5b80325dc2ebb5c511efc32e0b369b6679badbff4214e15bc3004af406a13d7'){throw 'Unexpected allocation path'}
 }
 if(!$Apply){'Supported build. No change.';return}
 if($IncludeElevation){Set-ExaBlock $velocity $patchedVelocity}
 try {
  Write-Verified $block
 } catch {
  $failure=$_
  $incomplete=$false
  try {Write-Verified $before} catch {$incomplete=$true}
  if($IncludeElevation){
   try {Set-ExaBlock $patchedVelocity $velocity} catch {$incomplete=$true}
  }
  if($incomplete){throw 'Rollback incomplete. Exit without saving.'}
  throw $failure
 }
 if($IncludeElevation){'Verified elevation v0.2 with AABB v0.1.'}
 "Verified AABB v0.1 in RAM $(Get-ExaDigest $block). CPU remains paused."
} finally {$socket.Dispose();$deadline.Dispose()}
