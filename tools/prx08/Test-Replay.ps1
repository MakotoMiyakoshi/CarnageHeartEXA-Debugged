#Requires -Version 7.2
param([string]$Lab,[string]$Iso,[string]$Root)
$ErrorActionPreference='Stop'
$exe="$Lab/PPSSPPWindows64.exe"
$ini=Get-Content "$Lab/ms/PSP/SYSTEM/ppsspp.ini"
foreach($arm in 'stock','active','repeat'){
 $ms="$Root/$arm"
 $dir="$ms/PSP/PLUGINS/EXATest"
 $main="$ms/PSP/PLUGINS/EXACombined"
 $null=New-Item "$ms/PSP/SYSTEM",$dir -ItemType Directory
 $ini|Set-Content "$ms/PSP/SYSTEM/ppsspp.ini"
 Copy-Item "$Root/turns.bin","$Root/poses.bin","$Root/input.bin","$Lab/verify.prx" $dir
 (Get-Content "$PSScriptRoot/plugin.ini").Replace('combined.prx','verify.prx')|Set-Content "$dir/plugin.ini" -Encoding ascii
 if($arm -ne 'stock'){
  $null=New-Item $main -ItemType Directory
  Copy-Item "$Lab/combined.prx","$PSScriptRoot/plugin.ini" $main
 }
 $cli=@('--windowed',"--memstick=$ms","--nand=$ms/PSP/NAND",$Iso)
 $proc=Start-Process -FilePath $exe -WorkingDirectory $Lab -ArgumentList $cli -WindowStyle Hidden -PassThru
 try{
  Start-Sleep -Seconds 8
  if($proc.HasExited){throw "Exit $arm"}
  $listener=@(netstat.exe -ano -p tcp|Select-String "LISTENING\s+$($proc.Id)\s*$").Count
  [ordered]@{arm=$arm;args=$cli;listeners=$listener;iso=(Get-FileHash $Iso).Hash;exe=(Get-FileHash $exe).Hash}|ConvertTo-Json|Set-Content "$Root/$arm.json"
  "$arm $((Get-Item "$dir/output.bin").Length)"
 }finally{
  if(!$proc.HasExited -and $proc.Path -eq (Resolve-Path $exe).Path){Stop-Process -Id $proc.Id;$null=$proc.WaitForExit(3000)}
 }
}
