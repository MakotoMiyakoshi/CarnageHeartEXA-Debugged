#Requires -Version 7.2
param([Parameter(Mandatory)][string]$Lab,[Parameter(Mandatory)][string]$Run,
 [Parameter(Mandatory)][int]$Port,
 [Parameter(Mandatory)][ValidateSet('Setup','Panel','Probe')][string]$Stage,
 [switch]$Jailor)
$ErrorActionPreference='Stop'
$null=New-Item -ItemType Directory -Force $Run
$run=(Resolve-Path $Run).Path
if((Get-FileHash "$Lab/r22zeroask.ppst").Hash -ne 'A3A0AE1B8463AF63A5C7B17C2C2848B504F1EF3E543DBD1D7160FE395FFFFDE2'){throw 'fixture'}
$ids=if($Jailor){2}else{3,33,5}
if($Jailor -and $Stage -eq 'Probe'){throw 'probe uses primary run'}
# Reuse the project debugger transport, restore and breakpoint helpers.
$helpers=Get-Content "$PSScriptRoot/Capture-HomeAway.ps1" -Raw
$helpers=$helpers.Substring($helpers.IndexOf('$arm='),$helpers.IndexOf('$ranges=')-$helpers.IndexOf('$arm='))
. ([scriptblock]::Create($helpers))
try{
 Suspend-Exa
 if((Invoke-Debugger @{event='game.status'}).game.id -ne 'ULJM05698'){throw 'edition'}
function Setup-Body($id){
 $null=Restore-Exa r22zeroask
 Assert-Sites 0
 $h=0x91d6500
 if((Word ($h+0x270)) -ne 5){throw 'card'}
 Int ($h+0x270) $id
 Break-Exa 0x8820c1c
 try{
 $null=Invoke-Debugger @{event='cpu.resume'}
 Start-Sleep -Milliseconds 250
 $null=Invoke-Debugger @{event='input.buttons.press';button='left';duration=5}
 Start-Sleep -Milliseconds 320
 $null=Invoke-Debugger @{event='input.buttons.press';button='circle';duration=5}
 for($k=0;$k -lt 120;$k++){Start-Sleep -Milliseconds 90;$s=Invoke-Debugger @{event='cpu.status'};if($s.stepping){break}}
 if($s.pc -ne 0x8820c1c){Suspend-Exa;throw "setup $($s.pc)"}
 }finally{Clear-Exa 0x8820c1c}
 $mgr=Get-Reg s0
 for($i=0;$i -lt (Word ($mgr+4));$i++){
 $a=Word ($mgr+8+4*$i)
 '{0:x} {1} {2:x} {3:x}' -f $a,(Word ((Word ($a+0x94))+0x270)),(Word ($a+0x1efc)),(Word ($a+0x1af0))
 }
}
function Save-Body($id){
 Setup-Body $id
 $u=Word ((Get-Reg s0)+8)
 $m=$u+0x1ae0
 foreach($k in 1..4+7..10+24..31){$a=Word ($m+16+4*$k);"$k $(if($a){Word ($a+0x180)}else{0})"}
 $null=Invoke-Debugger @{event='game.state.save';path="$run/b$id.ppst";wait=$true}
}
function Load-Body($id){
 $null=Invoke-Debugger @{event='game.state.load';path="$run/b$id.ppst";wait=$true}
 Suspend-Exa
 $script:mgr=Get-Reg s0
 $script:us=@(0..5|ForEach-Object {Word ($mgr+8+4*$_)})
 $script:pr=Word ($us[0]+0x1efc)
}
function Trial($id,$quick,$dir,$index,$intervene=$false){
 Load-Body $id
 $a=$us[$index]
 if((Word ((Word ($a+0x94))+0x270)) -ne $id -or (Word ($a+0x1efc)) -ne $pr){throw 'actor'}
 if($intervene){
  $slot=$a+0x1af0+4*10
  $back=Word ($a+0x1af0+4*2)
  if(!$back -or ([bool](Word $slot) -ne ($id -eq 5))){throw 'unexpected script table'}
  if($id -eq 5){Int $slot 0}else{Int $slot $back}
 }
 $op=if($quick){0xe1}else{0xde}
 $site=if($quick){0x88449c4}else{0x88444d4}
 Put $pr @($op,2,$dir,0,4,0,0,0,0xc2,2,120,0,0,0,0,0,0xc2,2,120,0,0,0,0,0)
 foreach($unit in $us){Int ($unit+0x1ef0) 90;Int ($unit+0x1f08) 2}
 Int ($a+0x1f08) 0
 $t=At-Exa $site
 if((Get-Reg s0) -ne $a){throw 'caller'}
 $scriptID=Get-Reg s2
 $code=Get-Reg v0
 $obj=Word ($a+0x1af0+4*$scriptID)
 $count=if($obj){Word ($obj+0x180)}else{0}
 $label="$id $quick $dir $index $scriptID $code $([int][bool]$obj) $count"
 $rows=foreach($dt in 0,33333,166665,333330,500000,1000000){
  if($dt){$null=Step-Exa $dt}
  $o=Read-ExaRange $a 0x1f20
  $vec=foreach($f in 0x30,0x38,0x50,0x58,0x60,0x64,0x68){[BitConverter]::ToSingle($o,$f).ToString('R',[cultureinfo]::InvariantCulture)}
  $state=foreach($f in 0x1ae0,0x1f08,0x1f10){[BitConverter]::ToInt32($o,$f)}
  "$label $dt $($vec -join ' ') $($state -join ' ')"
 }
 $prefix=if($intervene){'probe-'}else{''}
 $rows|Set-Content "$run/$prefix$id-$quick-$dir-$index.txt"
}
switch($Stage){
 'Setup'{foreach($id in $ids){Save-Body $id}}
 'Panel'{foreach($id in $ids){foreach($quick in 0,1){foreach($dir in 0..7){foreach($i in 1,3){Trial $id $quick $dir $i}};"$id $quick"}}}
 'Probe'{foreach($id in 3,33,5){foreach($i in 1,3){Trial $id 0 6 $i $true}}}
}
}finally{$socket.Dispose();$deadline.Dispose()}
