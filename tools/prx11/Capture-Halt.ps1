#Requires -Version 7.2
# Dedicated research instance only. Load the JP game with just v1.1.
param([Parameter(Mandatory)][string]$Lab,[Parameter(Mandatory)][string]$Run,
 [Parameter(Mandatory)][int]$Port)
$ErrorActionPreference='Stop'
$p=(New-Item $Run -ItemType Directory).FullName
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
  $d=[IO.File]::ReadAllBytes("$p/blocks/$($s[0]).bin")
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
function Test-ShotStop($fixture,$mode,$count=48,$pause=0){
 Restore-Exa ($fixture+'shot')
 Set-ExaReplay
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

try {
Suspend-Exa
Assert-Sites 1
$null=New-Item "$p/blocks" -ItemType Directory
foreach($s in $sites){[IO.File]::WriteAllBytes("$p/blocks/$($s[0]).bin",(Read-ExaRange $s[0] $s[1]))}
$out="$p/panel"
$null=New-Item $out -ItemType Directory
foreach($fixture in 'airap','c215'){
 $pause=if($fixture -eq 'airap'){20}else{16}
 foreach($mode in 'stop','control','all','off'){
 foreach($action in 'judge','retry'){
 foreach($arm in 'v10','v11'){
 foreach($rep in 1,2){
 if($rep -eq 2 -and ($arm -eq 'v10' -or $mode -ne 'stop')){continue}
 if($action -eq 'judge' -and $mode -ne 'control'){$n=31}
 elseif($mode -eq 'control'){$n=if($fixture -eq 'airap'){60}else{140}}
 else{$n=if($fixture -eq 'airap'){52}else{64}}
 Test-ShotStop $fixture $mode $n $pause
 }
 }
 }
 }
}
}finally{$socket.Dispose();$deadline.Dispose()}
