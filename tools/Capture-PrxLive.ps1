#Requires -Version 7.2
# Lab only. Call for one stage at a time on a dedicated isolated PPSSPP instance.
param([Parameter(Mandatory)][string]$Lab,[Parameter(Mandatory)][string]$Run,
 [Parameter(Mandatory)][int]$Port,
 [Parameter(Mandatory)][ValidateSet('long','panel','points')][string]$Stage)
$ErrorActionPreference='Stop'
$p=(Resolve-Path $Run).Path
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
@(0x08812474,268,"d5b80325dc2ebb5c511efc32e0b369b6679badbff4214e15bc3004af406a13d7","ded887aec29f68abf808ebb4eeecf42c42718d3b7c34d29d589e56a9c91152db"),
@(0x08813574,176,"d807b6d03cc207a14523d561bc7ff7b774e0e9d5969584d7817a1f16ebeb49af","0c0f5fe1a9e414fb2891470e86dac754b3f88f05577847d1ffdfcff4f050e8ac"),
@(0x0883f7f8,448,"d6175a6a15af65816a459ee216e4b1228af1a97e608c14b0bbf228ee2a784009","98916b3b45c83f408fbdf18302d70c6250b1aa589b5997fe8163542a7ea14c21"),
@(0x088503fc,1496,"06035cd7b40e0a3ee97f130cdd3d2a47100a497768719010c1c49ded4e452806","e640e52525ac722cdf78b459a3191952a0a4a9e7a40e6175fb79c995f7532e51"))
function Assert-Sites([int]$Mode){
 foreach($s in $sites){if((Get-Sha (Read-ExaRange $s[0] $s[1])) -ne $s[2+$Mode]){throw "site $($s[0]) mode $Mode"}}
}
function Set-ExaReplay {
 if(!(Invoke-Debugger @{event='cpu.status'}).stepping){throw 'not paused'}
 Assert-Sites 0
 foreach($s in $sites){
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
function Vec-Exa($a){
 $d=Read-ExaRange $a 12
 foreach($j in 0,4,8){[BitConverter]::ToSingle($d,$j)}
}
function Trace-Point($state,$folder,$tag,$who,$index,$name){
 Restore-Exa $state
 Set-ExaReplay
 $ranges=Get-Content "$lab/$folder/$tag-ranges.json" -Raw|ConvertFrom-Json
 $unit=$ranges[1+$who*2][0]
 $time=[long]((Get-Content "$lab/$folder/$tag-times.txt")[$index].Split(' ')[1])
 $null=Step-Exa ($time-(Invoke-Debugger @{event='cpu.status'}).us)
 for($i=0;$i -lt 60;$i++){
  $stamp=At-Exa 0x088505a8
  if((Get-Reg s0) -eq $unit){break}
 }
 if($i -eq 60){throw 'no conflict'}
 $lock=Get-Reg a2
 $dest=Get-Reg a1
 $pair=Read-ExaRange ($unit+0x9f74) 8
 $attack=[BitConverter]::ToInt32($pair,4)
 if($lock -ne [BitConverter]::ToInt32($pair,0) -or $attack -eq $lock -or $attack -lt 0){throw 'wrong lock'}
 $cache=Vec-Exa ($unit+0xaf60)
 $null=At-Exa 0x0881f034
 $target=Get-Reg v0
 if($target -ne $ranges[1+2*$lock][0]){throw "target $target expected $($ranges[1+2*$lock][0])"}
 $null=At-Exa 0x0883e31c
 $src=Get-Reg v0
 $point=Vec-Exa $src
 $null=At-Exa 0x088505b0
 if((Get-Reg v0) -ne 1){throw "failed lookup"}
 $got=Vec-Exa $dest
 $null=At-Exa 0x08850660
 if((Get-Reg a1) -ne $dest){throw 'not passed'}
 $final=Vec-Exa (Get-Reg a1)
 $after=Vec-Exa ($unit+0xaf60)
 [ordered]@{tag=$name;slot=$who;us=$stamp;lock=$lock;attack=$attack;offset=($src-$target);source=$point;returned=$got;consumed=$final;attackPoint=(Vec-Exa ($ranges[1+2*$attack][0]+0xa0b0));cache=$cache;after=$after;pairAfter=[Convert]::ToHexString((Read-ExaRange ($unit+0x9f74) 8))}|ConvertTo-Json -Compress|Tee-Object -FilePath "$p/$name.json"
 Assert-Sites 1
}
function Record-Exa($state,$folder,$tag,$n,$id){
 Restore-Exa $state
 Set-ExaReplay
 $ranges=Get-Content "$lab/$folder/$tag-ranges.json" -Raw|ConvertFrom-Json
 Copy-Item "$lab/$folder/$tag-ranges.json" "$out/$id-ranges.json"
 $lines=Get-Content "$lab/$folder/$tag-times.txt"
 for($i=0;$i -lt $n;$i++){
  $goal=[long]($lines[$i].Split(' ')[1])
  $now=Step-Exa ($goal-(Invoke-Debugger @{event='cpu.status'}).us)
  if([math]::Abs($now-$goal) -gt 2){throw "time $now $goal"}
  $file=[IO.File]::Open("$out/$id-$i.gz",'CreateNew')
  $zip=[IO.Compression.GZipStream]::new($file,[IO.Compression.CompressionLevel]::Fastest)
  try{foreach($range in $ranges){
   $data=Read-ExaRange $range[0] $range[1]
   if($data.Length -ne $range[1]){throw 'short'}
   $zip.Write($data,0,$data.Length)
  }}finally{$zip.Dispose();$file.Dispose()}
  "$i $now"|Add-Content "$out/$id-times.txt"
 }
 Assert-Sites 1
}

try {
 Suspend-Exa
 $game=(Invoke-Debugger @{event='game.status'}).game
 if($game.id -ne 'ULJM05698' -or $game.version -ne '1.01'){throw 'wrong fixture'}
 if($Stage -eq 'long'){
 Assert-Sites 1
 $null=New-Item "$p/blocks" -ItemType Directory
 foreach($s in $sites){[IO.File]::WriteAllBytes("$p/blocks/$($s[0]).bin",(Read-ExaRange $s[0] $s[1]))}
 Restore-Exa allsixshot
 Set-ExaReplay
 Step-Exa 133467
 Assert-Sites 1
 $out="$p/long";$Duration=310;$null=New-Item $out -ItemType Directory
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

 }elseif($Stage -eq 'panel'){
$out="$p/panel"
$null=New-Item $out -ItemType Directory
Record-Exa r22zero r25 zero 20 zero
Record-Exa r23finite r25 finite 20 finite
Record-Exa r23far r25 far 38 far
foreach($t in 'airap','airbeam','airu','airn','airplasma','airga','airfg','airbs','airm4','airm6','particle','corpuscle','c215'){Record-Exa ($t+'shot') r27 $t 15 $t}
$out="$p/panel"
Record-Exa r29agready r29 full 21 agrios
Record-Exa early19 r19 early1 27 early
Record-Exa mine20 r20 mine1 26 mine
$out="$p/panel"
foreach($t in 'airplasma','airfg','airbs'){Record-Exa ($t+'shot') r27b $t 15 ($t+'b')}
$null=New-Item "$p/aligned" -ItemType Directory
foreach($f in Get-ChildItem "$p/panel" -Filter 'airplasmab-*'){Copy-Item -LiteralPath $f.FullName -Destination "$p/aligned/$($f.Name.Replace('plasmab-','plasma-'))"}

 }else{
Trace-Point r22zero r25 zero 1 12 fire
Trace-Point r23finite r25 finite 1 12 finite
Trace-Point r23far r25 far 5 34 melee
Trace-Point r29agready r29 full 0 11 agrios
 }
}finally{$socket.Dispose();$deadline.Dispose()}
