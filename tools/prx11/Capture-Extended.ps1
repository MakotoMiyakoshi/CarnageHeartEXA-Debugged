param([Parameter(Mandatory)][string]$Lab,[Parameter(Mandatory)][string]$Run,
[Parameter(Mandatory)][int]$Port,
[ValidateSet('long','range','sight','dir','controls','weapons','f8')][string]$Stage)
$ErrorActionPreference='Stop'
$p=(Resolve-Path $Run).Path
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
function Record-Burst($fixture,$type,$ticks,$arm,$kind,$name,$steps){
 $file=if($fixture -eq 'f8'){'r22zero'}else{$fixture+'shot'}
 $null=Restore-Exa $file
 Set-ExaReplay
 $path=if($fixture -eq 'f8'){"$lab/r25/zero-ranges.json"}else{"$lab/r27/$fixture-ranges.json"}
 $ranges=Get-Content $path -Raw |ConvertFrom-Json
 $a=if($fixture -eq 'f8'){$ranges[3][0]}else{$ranges[1][0]}
 $base=$a+0x1ef0
 $prog=[BitConverter]::ToInt32((Read-ExaRange ($base+12) 4),0)
 $buf=Read-ExaRange $prog 128
 if($buf[0] -notin 0xe7,0xee -or [BitConverter]::ToInt32((Read-ExaRange ($base+24) 4),0) -ne 0){throw 'start'}
 function Chip($index,[byte[]]$bytes){
  [Array]::Clear($buf,8*$index,8)
  $bytes.CopyTo($buf,8*$index)
 }
 Chip 0 @(0xee,2,0,180,110,0,0,5)
 Chip 1 @(0xe9,2,0)
 if($type -eq 'dir'){Chip 1 @(0xc1,2)}
 function Fire($pos,$n){
  switch($type){
   'range'{Chip $pos @(0xe6,2,0,180,110,0,($n*8),0x10)}
   'sight'{Chip $pos @(0xeb,2,0,0,$n,1)}
   'dir'{Chip $pos @(0xe7,2,0,30,1,$n,1)}
  }
 }
 Fire 2 8
 Chip 3 @(0xc2,4,$ticks)
 Chip 7 @(0xdd,6,3)
 if($kind -eq 'normal'){Chip 7 @(0xc1,6)}
 Chip 6 @(0xd0,0x46,4)
 Fire 5 2
 $buf[41]=6
 if($kind -ne 'retry'){Chip 5 @(0xc1,6)}
 Chip 4 @(0xc2,4,120)
 Chip 8 @(0xc2,0,120)
 Chip 10 @(0xc2,4,120)
 Chip 14 @(0xc2,0,120)
 $null=Invoke-Debugger @{event='memory.write';address=$base;base64=[Convert]::ToBase64String([BitConverter]::GetBytes([int]90))}
 $null=Invoke-Debugger @{event='memory.write';address=$prog;base64=[Convert]::ToBase64String($buf)}
 $begin=(Invoke-Debugger @{event='cpu.status'}).us
 $rows=for($i=0;$i -lt $steps;$i++){
  if($steps -eq 0){throw 'steps'}
  if($kind -ne 'normal' -and $i -eq 0){$i=[math]::Max(0,($ticks-5))}
  $time=Step-Exa $(if($i -eq 0 -or ($kind -ne 'normal' -and $i -eq ($ticks-5))){150000+33333*$i}else{33333})
  $rec=Read-ExaRange ($base+24) 16
  $ammo=Read-ExaRange ($a+0xa304) 20
  $vals=foreach($z in $rec,$ammo){for($k=0;$k -lt $z.Length;$k+=4){[BitConverter]::ToInt32($z,$k)}}
  "$i $($time-$begin) "+($vals -join ' ')
 }
 Assert-Sites 1
 $rows|Set-Content "$out/$name.txt"
 "$name $($rows[-1])"
}

try{
 Suspend-Exa
 Assert-Sites 1
 # Use the fifth and four previous blocks from the same fresh RC1 launch.
 # Capture-Halt.ps1 creates this private blocks directory.
 $out="$p/extended"
 $null=New-Item $out -ItemType Directory -Force
 switch($Stage){
 'long'{
Suspend-Exa
Assert-Sites 1
Restore-Exa allsixshot
Set-ExaReplay
if((Step-Exa 133467) -ne 137636598){throw 'clock'}
$out="$p/long";$Duration=310;$null=New-Item $out -ItemType Directory
Assert-Sites 1
 $records=[Collections.Generic.List[object]]::new()
 $pool=0x094ef3a0
 function Get-Pool {
  $bytes=Read-ExaRange $pool (16+1280*464)
  if([BitConverter]::ToUInt32($bytes,4) -ne 1280 -or [BitConverter]::ToUInt32($bytes,12) -ne ($pool+16)){return $null}
  return ,$bytes
 }
 if(!(Get-Pool)){throw "No pool at start"}
  $begin=(Invoke-Debugger @{event='cpu.status'}).us
  $null=Invoke-Debugger @{event='cpu.resume'}
  do {
   Start-Sleep -Milliseconds 900
   $status=Invoke-Debugger @{event='cpu.status'}
   if($status.stepping -or $status.us -le $begin){throw 'Unexpected stop'}
   $bytes=Get-Pool
   if(!$bytes){break}
   $path=Join-Path $out ("pool-{0:D4}.gz" -f $records.Count)
   $file=[IO.File]::Open($path,'CreateNew')
   $zip=[IO.Compression.GZipStream]::new($file,[IO.Compression.CompressionLevel]::Fastest)
   try {$zip.Write($bytes,0,$bytes.Length)} finally {$zip.Dispose();$file.Dispose()}
   $records.Add([pscustomobject]@{us=$status.us;file=[IO.Path]::GetFileName($path)})
  } while(($status.us-$begin) -lt 1000000*$Duration)

 Suspend-Exa
 Assert-Sites 1
 $game=(Invoke-Debugger @{event='game.status'}).game
 [pscustomobject]@{id=$game.id;revision=$game.version;begin=$begin;ended=$status.us;released=(!$bytes);test=$true;bundle=$true;seconds=$Duration;records=$records}|ConvertTo-Json -Depth 5|Set-Content "$out/summary.json"
 "$begin $($status.us) $($records.Count)"

 }
 'range'{$type='range'
foreach($t in 5..50){
 Record-Burst airap $type $t v11 retry "$type-$t" ($t+25)
}
 }
 'sight'{$type='sight'
foreach($t in 5..50){
 Record-Burst airap $type $t v11 retry "$type-$t" ($t+25)
}
 }
 'dir'{foreach($t in 5..56){Record-Burst airap dir $t v11 retry "dir-$t" ($t+31)}}
 'controls'{
foreach($type in 'range','sight'){
 foreach($arm in 'v10','v11'){
 Record-Burst airap $type 23 $arm normal "airap-$type-normal-$arm" 53
 }
 Record-Burst airap $type 23 v10 retry "airap-$type-legacy" 48
 Record-Burst airap $type 23 v11 retry "airap-$type-repeat" 48
}
foreach($type in 'range','sight'){Record-Burst f8 $type 23 v11 retry "f8-$type-test" 74}
 }
 'weapons'{
foreach($f in 'airga','airn','airfg','airbs','particle','corpuscle','airplasma','airu','c215'){
 foreach($type in 'range','sight'){
 Record-Burst $f $type 23 v11 retry "$f-$type-test" 62
 }
}
 }
 'f8'{
foreach($type in 'range','sight'){
 Record-Burst f8 $type 23 v11 retry "f8-$type-long" 104
 foreach($arm in 'v10','v11'){Record-Burst f8 $type 23 $arm normal "f8-$type-normal-$arm" 190}
}
 }
 }
}finally{$socket.Dispose();$deadline.Dispose()}
