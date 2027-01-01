#Requires -Version 7.2
param([Parameter(Mandatory)][string]$Lab,[Parameter(Mandatory)][string]$Iso,
      [Parameter(Mandatory)][string]$OutputDirectory)
$ErrorActionPreference='Stop'
$Lab=(Resolve-Path $Lab).Path
$Iso=(Resolve-Path $Iso).Path
$exe=Join-Path $Lab 'PPSSPPWindows64.exe'
$prx=Join-Path $Lab 'elevation.prx'
$cfg=Join-Path $Lab 'ms/PSP/SYSTEM/ppsspp.ini'
$ini=Get-Content $cfg
$hash=(Get-FileHash $Iso).Hash
if($hash -ne 'f1c32a6ac0243e2043c4b0a5ec2e8d3234a90d24f2fc05bccb5da8caaf847289'){throw 'Wrong fixture'}
$null=New-Item $OutputDirectory -ItemType Directory
$root=(Resolve-Path $OutputDirectory).Path
if($root -match '\s' -or $Iso -match '\s'){throw 'Use paths without spaces in this test harness'}
Add-Type @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class ProbeTitle {
    delegate bool Visit(IntPtr window, IntPtr data);
    [DllImport("user32.dll")] static extern bool EnumWindows(Visit cb, IntPtr data);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr w, out uint p);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr w, StringBuilder s, int n);
    public static string Read(uint id) {
        string found="";
        EnumWindows((w,d)=>{
            uint p; GetWindowThreadProcessId(w,out p);
            if(p==id){var s=new StringBuilder(512); GetWindowText(w,s,512);
                if(s.Length>found.Length)found=s.ToString();}
            return true;
        },IntPtr.Zero);
        return found;
    }
}
'@
foreach($arm in 'absent','wrong','disabled','enabled','repeat'){
 $ms=Join-Path $root $(if($arm -eq 'repeat'){'enabled'}else{$arm})
 $dir="$ms/PSP/PLUGINS/EXAElevation"
 $log="$dir/status.txt"
 $settings="$ms/PSP/SYSTEM/ppsspp.ini"
 if($arm -ne 'repeat'){
  $null=New-Item "$ms/PSP/SYSTEM",$dir -ItemType Directory
  $copy=$ini -replace '^DebuggerEnabled = .*','DebuggerEnabled = False' -replace '^GeDebuggerEnabled = .*','GeDebuggerEnabled = False'
  if($arm -eq 'disabled'){$copy=$copy -replace '^EnablePlugins = .*','EnablePlugins = False' -replace '^LoadPlugins = .*','LoadPlugins = False'}
  $copy|Set-Content $settings
  if($arm -ne 'absent'){
   Copy-Item $prx $dir
   $game=if($arm -eq 'wrong'){'ULJM00000'}else{'ULJM05698'}
   (Get-Content "$PSScriptRoot/plugin.ini").Replace('ULJM05698',$game)|Set-Content "$dir/plugin.ini" -Encoding ascii
  }
 }
 if($arm -eq 'repeat'){Move-Item -LiteralPath $log -Destination "$dir/previous.txt"}
 $before=if(Test-Path $log){[IO.File]::ReadAllText($log)}else{''}
 $cli=@('--windowed',"--memstick=$ms","--nand=$ms/PSP/NAND",$Iso)
 $elapsed=[Diagnostics.Stopwatch]::StartNew()
 $proc=Start-Process -FilePath $exe -WorkingDirectory $Lab -ArgumentList $cli -WindowStyle Hidden -PassThru
 try{
  $seen=$null
  for($j=0;$j -lt 32;$j++){
   Start-Sleep -Milliseconds 250
   if($proc.HasExited){throw "Unexpected exit in $arm"}
   if($null -eq $seen -and (Test-Path $log) -and (Get-Item $log).Length -gt $before.Length){$seen=$elapsed.ElapsedMilliseconds}
  }
  $title=[ProbeTitle]::Read($proc.Id)
  $listener=@(netstat.exe -ano -p tcp|Select-String "LISTENING\s+$($proc.Id)\s*$").Count
  $after=if(Test-Path $log){[IO.File]::ReadAllText($log)}else{''}
  $config=Get-Content $settings
  [ordered]@{arm=$arm;title=$title;pid=$proc.Id;args=$cli;before=$before;after=$after;seen_ms=$seen;
    elapsed_ms=$elapsed.ElapsedMilliseconds;listeners=$listener;alive=!$proc.HasExited;iso=$hash;
    exe=(Get-FileHash $exe).Hash;profile=(Get-FileHash $settings).Hash;
    flags=@($config|Where-Object {$_ -match '^(EnablePlugins|LoadPlugins|EnableCheats|AutoLoadSaveState|ShowDebuggerOnLoad|DebuggerEnabled|GeDebuggerEnabled) = '});
    plugin=if(Test-Path "$dir/elevation.prx"){(Get-FileHash "$dir/elevation.prx").Hash};
    manifest=if(Test-Path "$dir/plugin.ini"){Get-Content "$dir/plugin.ini" -Raw}
  }|ConvertTo-Json -Depth 4|Set-Content "$root/$arm.json"
  "$arm $title $($after.Length) $listener"
 }finally{
  if(!$proc.HasExited -and $proc.Path -eq $exe){Stop-Process -Id $proc.Id; $null=$proc.WaitForExit(3000)}
 }
}
