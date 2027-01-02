#Requires -Version 7.2
param([Parameter(Mandatory)][string]$Lab,[Parameter(Mandatory)][string]$Run,
 [Parameter(Mandatory)][int]$Port,
 [ValidateSet('Panel','Order','Patched','Reverse','Actions')][string]$Stage='Panel',
 [string]$BlockDirectory)
$ErrorActionPreference='Stop'
if((Get-FileHash "$Lab/r22zero.ppst").Hash -ne 'CC3E5665178548924D8519A99147FF95AA744E40AC1F69057203C7E0255D833D' -or
   (Get-FileHash "$Lab/r25/zero-ranges.json").Hash -ne 'C5BAB53FCEE22938ACA059F63115861A6DB52C5BD25C50398D39C666B38804D0'){throw 'wrong checkpoint'}
if($Stage -eq 'Patched' -and !$BlockDirectory){throw 'Provide local v1.1 runtime blocks'}
$null=New-Item -ItemType Directory -Force $Run

$arm='v11'
$socket=[Net.WebSockets.ClientWebSocket]::new()
$socket.Options.AddSubProtocol('debugger.ppsspp.org')
$deadline=[Threading.CancellationTokenSource]::new(1200000)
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
 $null=$socket.ConnectAsync([uri]"ws://127.0.0.1:$Port/debugger",$deadline.Token).GetAwaiter().GetResult()
 $null=Invoke-Debugger @{event='client.config.set';acknowledgeDeferred=$true}

function Read-ExaRange($a,$n){return ,([Convert]::FromBase64String((Invoke-Debugger @{event='memory.read';address=$a;size=$n}).base64))}
function Get-Sha($d){[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($d))}
function Suspend-Exa {
 if(!(Invoke-Debugger @{event='cpu.status'}).stepping){$null=Invoke-Debugger @{event='cpu.stepping'}; Start-Sleep -Milliseconds 120}
}
function Restore-Exa($name){
 $null=Invoke-Debugger @{event='game.state.load';path=(Resolve-Path "$lab/$name.ppst").Path;wait=$true}
 Suspend-Exa
 "$name $((Invoke-Debugger @{event='cpu.status'}).us) $([BitConverter]::ToInt32((Read-ExaRange 0x94ef3a4 4),0))"
}
$sites=@(
@(0x08844290,472,"8e90414938259107727f22625c23a3afd00b212d21d0bb57692a45c292a5dbc7","4eddca17f9950a2e4c24e7e52e18267ecebc14e763ff54ce2bccdb1ed897f063"),
@(0x08812474,268,"d5b80325dc2ebb5c511efc32e0b369b6679badbff4214e15bc3004af406a13d7","ded887aec29f68abf808ebb4eeecf42c42718d3b7c34d29d589e56a9c91152db"),
@(0x08813574,176,"d807b6d03cc207a14523d561bc7ff7b774e0e9d5969584d7817a1f16ebeb49af","0c0f5fe1a9e414fb2891470e86dac754b3f88f05577847d1ffdfcff4f050e8ac"),
@(0x0883f7f8,448,"d6175a6a15af65816a459ee216e4b1228af1a97e608c14b0bbf228ee2a784009","98916b3b45c83f408fbdf18302d70c6250b1aa589b5997fe8163542a7ea14c21"),
@(0x088503fc,1496,"06035cd7b40e0a3ee97f130cdd3d2a47100a497768719010c1c49ded4e452806","e640e52525ac722cdf78b459a3191952a0a4a9e7a40e6175fb79c995f7532e51"))
function Assert-Sites([int]$Mode){
 foreach($s in $sites){if((Get-Sha (Read-ExaRange $s[0] $s[1])) -ne $s[2+([int]($Mode -and ($s[0] -ne 0x8844290 -or $arm -ne "v10")))]){throw "site $($s[0]) mode $Mode"}}
}
function Set-ExaReplay {
 if(!(Invoke-Debugger @{event='cpu.status'}).stepping){throw 'not paused'}
 Assert-Sites 0
 foreach($s in $sites){
  if($arm -eq 'v10' -and $s[0] -eq 0x8844290){continue}
  $d=[IO.File]::ReadAllBytes("$BlockDirectory/$($s[0]).bin")
  if((Get-Sha $d) -ne $s[3]){throw "wrong block"}
  $null=Invoke-Debugger @{event='memory.write';address=$s[0];base64=[Convert]::ToBase64String($d)}
 }
 Assert-Sites 1
}
function Step-Exa([long]$us){
 $start=(Invoke-Debugger @{event='cpu.status'}).us
 $null=Invoke-Debugger @{event='cpu.runUntilTime';relativeUs=$us}
 for($k=0;$k -lt 900;$k++){
  Start-Sleep -Milliseconds 10
  $after=Invoke-Debugger @{event='cpu.status'}
  if($after.stepping -and $after.us -gt $start){return $after.us}
 }
 throw 'step timeout'
}
function Break-Exa($at){$null=Invoke-Debugger @{event="cpu.breakpoint.add";address=$at}}
function Clear-Exa($at){$null=Invoke-Debugger @{event="cpu.breakpoint.remove";address=$at}}
function Wait-Exa {
 $null=Invoke-Debugger @{event="cpu.resume"}
 for($i=0;$i -lt 120;$i++){Start-Sleep -Milliseconds 12;$r=Invoke-Debugger @{event="cpu.status"};if($r.stepping){return $r}}
 Suspend-Exa
 throw 'timeout breakpoint'
}
function Get-Reg($name){(Invoke-Debugger @{event="cpu.getReg";name=$name}).uintValue}
function At-Exa($pc) {
 Break-Exa $pc
 try{$s=Wait-Exa;if($s.pc -ne $pc){throw "unexpected $($s.pc)"};return $s.us}finally{Clear-Exa $pc}
}
function Word($addr){[BitConverter]::ToInt32((Read-ExaRange $addr 4),0)}
function Put($addr,[byte[]]$data){$null=Invoke-Debugger @{event='memory.write';address=$addr;base64=[Convert]::ToBase64String($data)}}
function Int($addr,[int]$v){ Put $addr ([BitConverter]::GetBytes($v)) }
$ranges=Get-Content "$lab/r25/zero-ranges.json" -Raw|ConvertFrom-Json
$units=0..5|ForEach-Object {$ranges[1+2*$_][0]}
Suspend-Exa
function Init([int]$j,[int]$delay=8,[int]$source=13,[int]$jump=1){
 $null=Restore-Exa r22zero
 Assert-Sites 0
 if((Invoke-Debugger @{event='cpu.status'}).us -ne 239988778){throw 'anchor'}
 if((Invoke-Debugger @{event='game.status'}).game.id -ne 'ULJM05698'){throw 'edition'}
 $pr=Word ($units[0]+0x1efc)
 $buf=[byte[]]::new(128)
 function Chip($index,[byte[]]$bytes){$bytes.CopyTo($buf,8*$index)}
 Chip 0 @(0xf1,2,0)
 Chip 1 @(0xc5,2,1,8)
 Chip 2 @(0xc1,4)
 Chip 6 @(0xc5,4,2,$source)
 Chip 10 @(0xd5,0x26,3)
 Chip 9 @(0xc1,1)
 Chip 11 @(0xc1,7)
 Chip 12 @(0xc2,2,$delay)
 if($jump){Chip 13 @(0xe0,2,8,0)}else{Chip 13 @(0xc1,2)}
 Chip 14 @(0xc2,2,120)
 Put $pr $buf
 for($i=0;$i -lt 6;$i++){
 $u=$units[$i];$a=$u+0x1ef0
 if((Word ($a+12)) -ne $pr -or (Word ($a+24)) -ne 0){throw 'program'}
 Int $a 90
 Int ($u+0xaf18) (100*($j+1))
 if($i -eq $j){Int ($a+24) 12}
 }
}
function Capture-Panel([string[]]$arms) {
foreach($arm in $arms){
 $delay=if($arm -eq 'late'){13}else{8}
 $srcId=if($arm -eq 'code'){16}else{13}
 foreach($j in 0..5){
  Init $j $delay $srcId ([int]($arm -ne 'idle'))
  if($arm -eq 'v11'){Set-ExaReplay}
  $time=Step-Exa (1150000+33333*($delay-3))
  $lines=foreach($t in -2..4){
   if($t -gt -2){$time=Step-Exa 33333}
   for($i=0;$i -lt 6;$i++){
    $o=Read-ExaRange ($units[$i]+0x1ae0) 0x9460
    $v=foreach($off in 0x1ae0,0x1f08,0x1f0c,0x1f10,0x9f74,0xaf18,0xaf1c,0xaf20){[BitConverter]::ToInt32($o,($off-0x1ae0))}
    "$t $time $i "+($v -join ' ')
   }
  }
  Assert-Sites ([int]($arm -eq 'v11'))
  $lines|Set-Content "$run/$arm-$j.txt"
 }
 "$arm done"
}
}
function Trace-Order([int]$j){
 Init $j
 $null=Step-Exa 1349998
 $actor=$units[$j]
 $pcs=@(0x0885501c,0x08846d0c,0x08846d14,0x08844820,0x08844938)
 $log=[Collections.Generic.List[string]]::new()
 try{
  foreach($pc in $pcs){Break-Exa $pc}
  for($n=0;$n -lt 18;$n++){
   $s=Wait-Exa
   $who=Get-Reg s0
   $arg=Get-Reg a0
   $key=switch($s.pc){
    0x0885501c {'z';if((Get-Reg s4) -ne $actor){throw 'height target'}}
    0x08846d0c {'judge';if($arg -ne $actor){throw 'judge target'}}
    0x08846d14 {'return'}
    0x08844820 {'jump';$who=$arg}
    0x08844938 {'accepted'}
    default {throw "unexpected $($s.pc)"}
   }
   $slot=[array]::IndexOf([int[]]$units,[int]$who)
   if($slot -lt 0){throw "unit $who"}
   $motion=Word ($actor+0x1ae0)
   $z=[BitConverter]::ToSingle((Read-ExaRange ($actor+0x74) 4),0)
   $ret=Get-Reg v0
   $log.Add("$key $slot $motion $z $ret $($s.us)")
  }
 }finally{foreach($pc in $pcs){Clear-Exa $pc}}
 $log|Set-Content "$run/order-$j.txt"
}
function Trace-Write([int]$j){
 Init $j
 $null=Step-Exa 1349998
 $actor=$units[$j]
 $addr=$actor+0x74
 $null=Invoke-Debugger @{event='memory.breakpoint.add';address=$addr;size=4;read=$false;write=$true;change=$true;enabled=$true;log=$false}
 try{
  $s=Wait-Exa
  $z=[BitConverter]::ToSingle((Read-ExaRange $addr 4),0)
  $pcs=foreach($u in $units){Word ($u+0x1f0c)}
  "$($s.pc) $($s.us) $z $pcs"|Set-Content "$run/write-$j.txt"
 }finally{$null=Invoke-Debugger @{event='memory.breakpoint.remove';address=$addr;size=4}}
}
function Reverse-Order {
 foreach($j in 0..5){
  Init $j
  $pr=Word ($units[0]+0x1efc)
  # Judge first. The two branches write altitude to different counters.
  Put ($pr+48) @(0xd5,0x35,3,0,0,0,0,0)
  Put ($pr+72) @(0xc5,2,2,13,0,0,0,0)
  Put ($pr+88) @(0xc5,6,3,13,0,0,0,0)
  Put ($pr+80) @(0xc1,0,0,0,0,0,0,0)
  $null=Step-Exa 1349998
  foreach($u in $units){Int ($u+0xaf20) -10000;Int ($u+0xaf24) -10000}
  $null=Step-Exa 33333
  $rows=foreach($u in $units){
    "$(Word ($u+0x9f74)) $(Word ($u+0xaf20)) $(Word ($u+0xaf24))"
  }
  Assert-Sites 0
  $rows|Set-Content "$run/reverse-$j.txt"
 }
}
$cases=[ordered]@{
 fire=@(4,0xe7,2,0,30,1,2,1)
 melee=@(5,0xe3,2,0,0)
 guard=@(6,0xe4,2,0,15,0)
 special=@(7,0xe5,2,0,0)
 move=@(1,0xde,2,0,0,60,0)
 turn=@(2,0xdf,2,0,0,90,0)
 lock=@(11,0xf1,2,3)
 jump=@(3,0xe0,2,8,0)
 fireAsJump=@(3,0xe7,2,0,30,1,2,1)
}
function Run-Case($name,$j){
 Init $j 8 16
 $pr=Word ($units[0]+0x1efc)
 $cmd=$cases[$name]
 Put ($pr+82) @($cmd[0])
 Put ($pr+104) $cmd[1..($cmd.Length-1)]
 Int ($units[$j]+0xaf24) (100*(6-$j))
 $null=Step-Exa 1349998
 $lines=foreach($t in -1..2){
  if($t -ge 0){$null=Step-Exa 33333}
  for($i=0;$i -lt 6;$i++){
   $o=Read-ExaRange ($units[$i]+0x1ae0) 0x9460
   $v=foreach($off in 0x1ae0,0x1f08,0x1f0c,0x1f10,0x9f74,0xaf1c,0xaf20){[BitConverter]::ToInt32($o,($off-0x1ae0))}
   "$t $i "+($v -join ' ')
  }
 }
 Assert-Sites 0
 $lines|Set-Content "$run/$name-$j.txt"
 "$name $j "+($lines[6+$j])+" | "+($lines[6])+" | "+($lines[11])
}

try{
 switch($Stage){
 'Actions'{foreach($j in 0..5){foreach($case in $cases.Keys){Run-Case $case $j}}}
 'Panel'{
 Init 3
$ids=foreach($u in $units){"$(Word ($u+0x9f84)) $(Word ($u+0x9f88)) $(Word ($u+0x1ef0))"}
$ids|Set-Content "$run/identity.txt"

 Capture-Panel @('z','repeat','late','code','idle')
 }
 'Order'{foreach($j in 0..5){Trace-Order $j;Trace-Write $j}}
 'Patched'{Capture-Panel @('v11')}
 'Reverse'{Reverse-Order}
 }
}finally{$socket.Dispose();$deadline.Dispose()}
