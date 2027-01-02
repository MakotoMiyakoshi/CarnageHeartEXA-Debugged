#Requires -Version 7.2
param([Parameter(Mandatory)][string]$Lab,[Parameter(Mandatory)][string]$Run,
 [Parameter(Mandatory)][int]$Port,
 [Parameter(Mandatory)][ValidateSet('Save','Actions','Self','Stop')][string]$Stage)
$p=(Resolve-Path $Run).Path
$run="$p/ha"
$ErrorActionPreference='Stop'
if((Get-FileHash "$Lab/r22zero.ppst").Hash -ne 'CC3E5665178548924D8519A99147FF95AA744E40AC1F69057203C7E0255D833D' -or
   (Get-FileHash "$Lab/r25/zero-ranges.json").Hash -ne 'C5BAB53FCEE22938ACA059F63115861A6DB52C5BD25C50398D39C666B38804D0'){throw 'wrong checkpoint'}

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
function Word($addr){[BitConverter]::ToInt32((Read-ExaRange $addr 4),0)}
function Put($addr,[byte[]]$data){$null=Invoke-Debugger @{event='memory.write';address=$addr;base64=[Convert]::ToBase64String($data)}}
function Int($addr,[int]$v){ Put $addr ([BitConverter]::GetBytes($v)) }
$ranges=Get-Content "$lab/r25/zero-ranges.json" -Raw|ConvertFrom-Json
$units=0..5|ForEach-Object {$ranges[1+2*$_][0]}
Suspend-Exa
try {
$img=0x08cd3a00
$anchors=@(0x8820c1c,0x8820c5c,0x8846d0c,0x8846d4c,0x8846d88,0x8855098)
$path="$p/blocks"
if((Get-FileHash "$p/combined.prx").Hash -ne 'fa3de763398f38a0ef97ecd84530379a58fc5f5546e768eea6b52014911b76a3'){throw 'PRX'}
if((Invoke-Debugger @{event='game.status'}).game.id -ne 'ULJM05698'){throw 'edition'}
if($Stage -eq 'Save'){
 Assert-Sites 1
 $null=New-Item $path -ItemType Directory
 foreach($s in $sites){[IO.File]::WriteAllBytes("$path/$($s[0]).bin",(Read-ExaRange $s[0] $s[1]))}
 foreach($a in $anchors){[IO.File]::WriteAllBytes("$path/$a.bin",(Read-ExaRange $a 4))}
 [IO.File]::WriteAllBytes("$path/module.bin",(Read-ExaRange $img 0x2efc))
}
$module=[IO.File]::ReadAllBytes("$path/module.bin")
if((Get-Sha $module) -ne '6e577275026faf4b50511c92b452ecb0d642f8fb6ee89006aa3e9c1a27451342'){throw 'module build/layout'}
$offsets=@(0xe70,0xe7c,0xbbc,0xc6c,0xc38,0xc04)
foreach($i in 0..5){
 $b=[IO.File]::ReadAllBytes("$path/$($anchors[$i]).bin")
 if($b.Length -ne 4 -or [BitConverter]::ToUInt32($b,0) -ne (0x0c000000+(($img+$offsets[$i]) -shr 2))){throw 'hook'}
}
if($Stage -eq 'Save'){return}
$dst=$img-0x20000
$rel=@()
foreach($off in (0x58..0x98+0xbbc..0xdfc+0xe70..0xe80)){
 if($off%4){continue}
 $w=[BitConverter]::ToUInt32($module,$off)
 if(($w -shr 26) -eq 15 -and ($w -band 65535) -eq 0x8cd){$w-=2}
 elseif(($w -shr 26) -in 2,3 -and ($w -band 0x3ffffff) -ge ($img/4) -and ($w -band 0x3ffffff) -lt (($img+0x2efc)/4)){$w-=0x8000}
 else{continue}
 $rel+=$off;[BitConverter]::GetBytes([uint32]$w).CopyTo($module,$off)
}
if($rel.Count -ne 11){throw 'relocation count'}
function Install-Sample {
 if(!(Invoke-Debugger @{event='cpu.status'}).stepping){throw 'pause required'}
 foreach($s in $sites){if((Get-FileHash "$path/$($s[0]).bin").Hash -ne $s[3]){throw 'block'}}
 foreach($guard in @(
 @(0x08820a2c,756,'aa02fdcefee8d707298cc8a2d8be8ed1c7f4bfe2ce354e2a1789f159385195b0'),
 @(0x08846cac,340,'aa390e19aa1bd67c7ceb0498e1e3a8062c59712e7face31650d840ff44c33eae'),
 @(0x08854c34,2444,'1bbf4a19105039c536dd72b109db64e34a3d636a8ae2d2246532d8baa9d47c14'))){
 if((Get-Sha (Read-ExaRange $guard[0] $guard[1])) -ne $guard[2]){throw 'unexpected original code'}
 }
 Assert-Sites 0
 if((Get-Sha (Read-ExaRange $dst 0x2efc)) -ne (Get-Sha ([byte[]]::new(0x2efc)))){throw 'scratch unavailable'}
 foreach($s in $sites){Put $s[0] ([IO.File]::ReadAllBytes("$path/$($s[0]).bin"))}
 Assert-Sites 1
 if($profile -eq 'v11'){return}
 Put $dst $module
 foreach($a in $anchors){Int $a ([BitConverter]::ToInt32([IO.File]::ReadAllBytes("$path/$a.bin"),0)-0x8000)}
}
function Check-Phase {
 Assert-Sites 1
 if($profile -ne 'v11'){
 if((Word ($dst+0x22e8)) -ne 0 -or (Word ($dst+0x22ec)) -ne $units[0]){throw 'view'}
 if((Get-Sha (Read-ExaRange $dst 0x22e8)) -ne (Get-Sha ([byte[]]$module[0..0x22e7]))){throw 'module'}
 }
}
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
 Install-Sample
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
 Check-Phase
 $lines|Set-Content "$run/$name-$j.txt"
 "$name $j "+($lines[6+$j])+" | "+($lines[6])+" | "+($lines[11])
}
function Prepare-State($kind,$j,$heat,$source){
 Init $j 8 $source
 Install-Sample
 $pr=Word ($units[0]+0x1efc)
 $a=$units[$j]
 $hw=Word ($a+0x94)
 switch($kind){
 'shield'{
   if((Word ($hw+0x2bc)) -or (Word ($a+0xa2a0))){throw 'fixture'}
   Int ($hw+0x2bc) 9
   Int ($a+0xa2a0) 1
   Put ($pr+82) @(9)
   Put ($pr+104) @(0xed,2,0,0,0,0,0,0)
 }
 'heat'{
   Put ($pr+82) @(10)
   Put ($pr+104) @(0xe7,2,0,30,1,8,1,0)
 }
 }
 $null=Step-Exa 1349998
 if($heat){Int ($a+4) $heat}
}
function State-Trial($kind,$j=4,$heat=0,$steps=5){
 Prepare-State $kind $j $heat 16
 $a=$units[$j]
 $lines=foreach($t in -1..$steps){
  if($t -ge 0){$null=Step-Exa 33333}
  $v=foreach($i in 0..5){
    $o=Read-ExaRange ($units[$i]+0x1ae0) 0x9460
    foreach($off in 0x1ae0,0x1f0c,0x9f74,0xaf20,0xa2b0,0xa304){[BitConverter]::ToInt32($o,($off-0x1ae0))}
  }
  "$t $(Word ($a+4)) "+($v -join ' ')
 }
 Check-Phase
 $lines|Set-Content "$run/$kind-$j-$heat.txt"
}

function Test-Self($name){
 $j=2
 Init $j 8 16
 Install-Sample
 $pr=Word ($units[0]+0x1efc)
 $cmd=$cases[$name]
 $chip=[byte[]]::new(8)
 [byte[]]$v=$cmd[1..($cmd.Length-1)]
 $v.CopyTo($chip,0)
 if($name -eq 'guard'){$chip[4]=1}elseif($name -ne 'fire'){$chip[3]=1}
 Put ($pr+104) $chip
 Put ($pr+112) @(0xd0,0x20,$cmd[0],0,0,0,0,0)
 Put ($pr+120) @(0xc2,6,120,0,0,0,0,0)
 $u=$units[$j]
 $null=Step-Exa 1349998
 $rows=foreach($t in -1..30){
  if($t -ge 0){$null=Step-Exa 33333}
  $o=Read-ExaRange $u 0xb700
  $fields=foreach($off in 0x1f08,0x1f0c,0x1f10,0x1ae0,0xa304){[BitConverter]::ToInt32($o,$off)}
  $pose=Get-Sha ([byte[]]($o[0x30..0x7f]+$o[0x1ae0..0x1aff]))
  $pool=Read-ExaRange $ranges[0][0] (16+64*464)
  $cursor=[BitConverter]::ToInt32($pool,8)
  if($cursor -lt 0 -or $cursor -ge 64 -or [BitConverter]::ToInt32($pool,4) -ne 1280){throw 'pool limit'}
  "$t "+($fields -join ' ')+" $pose $cursor $(Get-Sha $pool)"
 }
 Check-Phase
 $rows|Set-Content "$run/self-$profile-$name.txt"
 "$name $profile $($rows[1])"
}

function Test-ShotStop($fixture,$mode,$count=48,$pause=0){
 Restore-Exa ($fixture+'shot')
 Install-Sample
 $ranges=Get-Content "$lab/r27/$fixture-ranges.json" -Raw |ConvertFrom-Json
 $a=$ranges[1][0]
 $base=$a+0x1ef0
 $prog=[BitConverter]::ToInt32((Read-ExaRange ($base+12) 4),0)
 $buf=Read-ExaRange $prog 128
 if($buf[0] -ne 0xe7){throw 'fire'}
 $buf[1]=0xf2;$buf[3]=30;$buf[5]=8;$buf[6]=1
 function Put-Chip([int]$index,[int]$op,[int]$dir,[int]$val){
  $pos=$index*8
  [array]::Clear($buf,$pos,8)
  $buf[$pos]=0xc0+$op;$buf[$pos+1]=$dir;$buf[$pos+2]=$val
 }
 Put-Chip 1 2 2 $pause
 Put-Chip 2 0x10 0x24 4
 Put-Chip 6 1 0 0
 switch($mode){
 'stop'{Put-Chip 3 0x1d 4 3}
 'all'{Put-Chip 3 0x1d 4 0}
 'off'{Put-Chip 3 0x29 4 5}
 'control'{Put-Chip 3 1 4 0}
 }
 Put-Chip 7 0x10 0x45 4
 Put-Chip 11 2 0 1
 Put-Chip 10 2 1 1
 if($action -eq "retry"){
  [array]::Copy($buf,0,$buf,56,8)
  $buf[57]=0xf4;$buf[61]=2
  Put-Chip 11 2 6 120
  Put-Chip 10 2 2 120
 }
 $null=Invoke-Debugger @{event='memory.write';address=$base;base64=[Convert]::ToBase64String([BitConverter]::GetBytes([int]90))}
 $null=Invoke-Debugger @{event='memory.write';address=$prog;base64=[Convert]::ToBase64String($buf)}
 $begin=(Invoke-Debugger @{event='cpu.status'}).us
 $rows=for($i=8;$i -lt $count;$i++){
  $time=Step-Exa $(if($i -eq 8){416664}else{33333})
  $rec=Read-ExaRange ($base+24) 16
  $ammo=Read-ExaRange ($a+0xa304) 20
  $vals=foreach($z in $rec,$ammo){for($k=0;$k -lt $z.Length;$k+=4){[BitConverter]::ToInt32($z,$k)}}
  $pool=Read-ExaRange $ranges[0][0] (16+464*64)
  if([BitConverter]::ToInt32($pool,8) -ge 64){throw 'window'}
  $born=0
  for($j=32;$j+448 -le $pool.Length;$j+=464){
   if([BitConverter]::ToInt32($pool,$j-8) -eq 1 -and [BitConverter]::ToInt32($pool,$j+420) -eq 0 -and [BitConverter]::ToSingle($pool,$j+404) -lt 0.034){$born++}
  }
  "$i $($time-$begin) "+($vals -join ' ')+" $born"
 }
 Assert-Sites 1
 $rows|Set-Content "$out/$fixture-$mode-$action-$arm-$rep.txt"
 "$fixture $mode $action $arm $rep $($rows[-1])"
}

switch($Stage){
'Actions'{
$profile='v12'
foreach($j in 2,3,0,5,1,4){foreach($name in $cases.Keys){$null=Run-Case $name $j};"slot $j"}
foreach($j in 1,4){State-Trial shield $j;State-Trial heat $j 2185 15}
}
'Self'{
foreach($name in 'jump','fire','guard','melee','move','turn','special'){
 foreach($profile in 'v11','v12'){Test-Self $name}
}
}
'Stop'{
# Retain historical filenames to pair each trace with the v1.1 panel.
$out="$p/stop";$null=New-Item $out -ItemType Directory -Force
$arm='v11';$profile='v12';$rep=1
foreach($fixture in 'airap','c215'){
 $pause=if($fixture -eq 'airap'){20}else{16}
 foreach($mode in 'stop','control'){
 foreach($action in 'judge','retry'){
 if($mode -eq 'control'){$n=if($fixture -eq 'airap'){60}else{140}}
 elseif($action -eq 'judge'){$n=31}
 else{$n=if($fixture -eq 'airap'){52}else{64}}
 Test-ShotStop $fixture $mode $n $pause
 }
 }
}
}
}
} finally {$socket.Dispose();$deadline.Dispose()}
