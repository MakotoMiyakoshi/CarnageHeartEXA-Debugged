#Requires -Version 7.2
# Private disposable PPSSPP only. Checkpoint restoration replaces the running game.
param([Parameter(Mandatory)][string]$Lab,[Parameter(Mandatory)][string]$Root,
 [Parameter(Mandatory)][int]$Port,
 [Parameter(Mandatory)][ValidateSet('Save','Panel','Long','Match','Sync','Targets','Stop')][string]$Stage,
 [ValidateSet(12,13)][int]$Version=13)
$ErrorActionPreference='Stop'
$p=(Resolve-Path $Root).Path
$run="$p/test13"
$arm13=$Version
if((Get-FileHash "$run/combined.prx").Hash -ne '9fe2f9d22afd165ed224c24b99a3855a7242d584389acd3e350c0d2ea7274f20'){throw 'build'}
$src=Get-Content "$PSScriptRoot/../prx11/Capture-Extended.ps1"
. ([scriptblock]::Create((($src[5..49]+(Get-Content "$PSScriptRoot/../Capture-PrxLive.ps1")[60..82]) -join "`n")))
try{
function Word($addr){[BitConverter]::ToInt32((Read-ExaRange $addr 4),0)}
function Put($addr,[byte[]]$data){$null=Invoke-Debugger @{event='memory.write';address=$addr;base64=[Convert]::ToBase64String($data)}}
function Int($addr,[int]$v){ Put $addr ([BitConverter]::GetBytes($v)) }
$ranges=Get-Content "$lab/r25/zero-ranges.json" -Raw|ConvertFrom-Json
$units=0..5|ForEach-Object {$ranges[1+2*$_][0]}
Suspend-Exa

 if((Invoke-Debugger @{event='game.status'}).game.id -ne 'ULJM05698'){throw 'edition'}
 if($Stage -eq 'Save'){
    Assert-Sites 1
    $bytes=Read-ExaRange 0x8cd3a00 0x33a4
    if((Get-Sha $bytes) -ne '29a183a5c03b7b0629717b1c26b5a74c5f613a327a662ee486473a05e2e438f9'){throw 'layout'}
    [IO.File]::WriteAllBytes("$run/native.bin",$bytes)
    return
 }
function Load-Body($id){
 $null=Invoke-Debugger @{event='game.state.load';path="$(if($id -eq 2){"$p/move47b"}else{"$p/move47"})/b$id.ppst";wait=$true}
 Suspend-Exa
 if((Invoke-Debugger @{event='cpu.status'}).pc -ne 0x8820c1c){throw 'anchor'}
 $script:mgr=Get-Reg s0
 $script:us=@(0..5|ForEach-Object {Word ($mgr+8+4*$_)})
 $script:pr=Word ($us[0]+0x1efc)
}
function Install-Arm($arm13){
 $path="$p/blocks"
 $module=if($arm13 -eq 13){[IO.File]::ReadAllBytes("$run/native.bin")}else{[IO.File]::ReadAllBytes("$path/module.bin")}
 $offsets=if($arm13 -eq 13){0x11b4,0x11c0,0xc18,0xcc8,0xc94,0xc60}else{0xe70,0xe7c,0xbbc,0xc6c,0xc38,0xc04}
 $expected=if($arm13 -eq 13){'29a183a5c03b7b0629717b1c26b5a74c5f613a327a662ee486473a05e2e438f9'}else{'6e577275026faf4b50511c92b452ecb0d642f8fb6ee89006aa3e9c1a27451342'}
 if((Get-Sha $module) -ne $expected){throw 'layout'}
 $img=0x08cd3a00
 $dst=$img-0x20000
 $anchors=@(0x8820c1c,0x8820c5c,0x8846d0c,0x8846d4c,0x8846d88,0x8855098)
 Assert-Sites 0
 foreach($guard in @(
 @(0x08820a2c,756,'aa02fdcefee8d707298cc8a2d8be8ed1c7f4bfe2ce354e2a1789f159385195b0'),
 @(0x08846cac,340,'aa390e19aa1bd67c7ceb0498e1e3a8062c59712e7face31650d840ff44c33eae'),
 @(0x08854c34,2444,'1bbf4a19105039c536dd72b109db64e34a3d636a8ae2d2246532d8baa9d47c14'))){
 if((Get-Sha (Read-ExaRange $guard[0] $guard[1])) -ne $guard[2]){throw 'unexpected original code'}
 }
 if((Get-Sha (Read-ExaRange $dst $module.Length)) -ne (Get-Sha ([byte[]]::new($module.Length)))){throw 'scratch'}
 for($off=0;$off -lt $(if($arm13 -eq 13){0x1ac8}else{0xe84});$off+=4){
 $w=[BitConverter]::ToUInt32($module,$off)
 if(($w -shr 26) -eq 15 -and ($w -band 65535) -eq 0x8cd){$w-=2}
 elseif(($w -shr 26) -in 2,3 -and ($w -band 0x3ffffff) -ge ($img/4) -and ($w -band 0x3ffffff) -lt (($img+$module.Length)/4)){$w-=0x8000}
 else{continue}
 [BitConverter]::GetBytes([uint32]$w).CopyTo($module,$off)
 }
 if($arm13 -eq 13){
 for($k=0x25f0;$k -lt 0x2630;$k+=4){
 $ptr=[BitConverter]::ToUInt32($module,$k)
 if($ptr -lt $img -or $ptr -ge $img+0x1ac8){throw 'jump table'}
 [BitConverter]::GetBytes([uint32]($ptr-0x20000)).CopyTo($module,$k)
 }}
 foreach($s in $sites){
 $b=[IO.File]::ReadAllBytes("$path/$($s[0]).bin")
 if((Get-Sha $b) -ne $s[3]){throw 'block'}
 Put $s[0] $b
 }
 Assert-Sites 1
 Put $dst $module
 foreach($i in 0..5){Int $anchors[$i] (0x0c000000+(($dst+$offsets[$i]) -shr 2))}
}

function Trial($id,$quick,$dir,$index){
 Load-Body $id;Install-Arm $arm13
 $a=$us[$index]
 if((Word ((Word ($a+0x94))+0x270)) -ne $id -or (Word ($a+0x1efc)) -ne $pr){throw 'actor'}
 if($Stage -eq 'Match'){
 # Isolate the inherited asymmetry of the starting pose. Only in the lab.
 foreach($off in 0x670,0x8a0,0xad0,0xd00){
  $block=Read-ExaRange ($a+$off) 0x230
  $block[3]=$block[3] -bxor 128
  for($j=16;$j -lt 528;$j+=16){
    foreach($byte in 7,11){$block[$j+$byte]=$block[$j+$byte] -bxor 128}
  }
  Put ($a+$off) $block
 }
 }
 $amount=if($Stage -in 'Long','Match'){120}else{4}
 $op=if($quick){0xe1}else{0xde}
 $site=if($quick){0x88449c4}else{0x88444d4}
 Put $pr @($op,2,$dir,0,$amount,0,0,0,0xc2,2,120,0,0,0,0,0,0xc2,2,120,0,0,0,0,0)
 foreach($unit in $us){Int ($unit+0x1ef0) 90;Int ($unit+0x1f08) 2}
 Int ($a+0x1f08) 0
 $t=At-Exa $site
 if((Get-Reg s0) -ne $a){throw 'caller'}
 $scriptID=Get-Reg s2
 $code=Get-Reg v0
 $obj=Word ($a+0x1af0+4*$scriptID)
 $count=if($obj){Word ($obj+0x180)}else{0}
 $label="$id $quick $dir $index $scriptID $code $([int][bool]$obj) $count"
 $mat=@{3=158791424;33=158658240;5=158771648;2=158638400}[$id]
 $detail=($id -in 3,33 -and !$quick -and $dir -in 6,7)
 $steps=if($detail){@(0)+(@(33333)*64)}else{0,33333,166665,333330,500000,1000000}
 $prefix=''
 if($Stage -in 'Long','Match'){$prefix=$Stage.ToLower();$steps=0..55}
 if($Stage -eq 'Sync'){$prefix='sync';$steps=0..7}
 $file="$run/$prefix$arm13-$id-$quick-$dir"
 $mem=[IO.MemoryStream]::new()
 foreach($dt in $steps){
  if($dt){if($prefix){$null=At-Exa 0x8820c1c}else{$null=Step-Exa $dt}}
  foreach($seg in @(@($a,0xb800),@($mat,0x1800))){
   $raw=Read-ExaRange $seg[0] $seg[1]
   $mem.Write($raw,0,$raw.Length)
  }
 }
 Assert-Sites 1
 [IO.File]::WriteAllBytes("$file.bin",$mem.ToArray())
 $mem.Dispose()
 $label|Set-Content "$file.txt"
}

function Install-Sample {Install-Arm 13}
switch($Stage){
 'Panel'{
foreach($id in 3,33,5,2){
 foreach($quick in 0,1){
 foreach($dir in 6,7,0,1,2,3,4,5){Trial $id $quick $dir 1}
 "$id $quick"
 }
}
 }
 'Match'{$arm13=13;Trial 33 0 6 1}
 'Long'{$arm13=13;foreach($id in 33,3){foreach($dir in 6,7){Trial $id 0 $dir 1}}}
 'Sync'{foreach($quick in 0,1){foreach($dir in 0..7){if(!$quick -and $dir -eq 6){continue};foreach($arm13 in 12,13){Trial 33 $quick $dir 1}};"$quick done"}}
 'Targets'{
 $v=Get-Content "$PSScriptRoot/../prx12/Capture-Snapshot.ps1" -Raw
 . ([scriptblock]::Create($v.Substring($v.IndexOf('function Init('),$v.IndexOf('function Prepare-State')-$v.IndexOf('function Init('))))
function Check-Phase {
 Assert-Sites 1
 if((Word 0x8cb6190) -ne 0 -or (Word 0x8cb6194) -ne $units[0]){throw 'view'}
}

 foreach($j in 1,4){foreach($name in $cases.Keys){$null=Run-Case $name $j}}
 }
 'Stop'{
$out="$run/stop";$null=New-Item $out -ItemType Directory -Force
$h=Get-Content "$PSScriptRoot/../prx11/Capture-Halt.ps1" -Raw
$h=$h.Replace("`r","")
$body=$h.Substring($h.IndexOf('function Test-ShotStop')).Split("try {`nSuspend-Exa")[0].Replace(' Set-ExaReplay',' Install-Sample')
if($body.Contains('New-Item')){throw 'delimiter'}
. ([scriptblock]::Create($body))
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
}finally{$socket.Dispose();$deadline.Dispose()}
