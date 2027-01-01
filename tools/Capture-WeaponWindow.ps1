param([Parameter(Mandatory)][ValidatePattern("^[a-zA-Z0-9]+$")][string]$Trial,[Parameter(Mandatory)][string]$OutputDirectory,[ValidateRange(1,240)][int]$Steps=15,[ValidateSet(24500,33000)][int]$Interval=24500,[int]$Port=43892,[switch]$Test,[switch]$Recycle,[switch]$SeedStale,[string]$BundleDir,[long[]]$SampleUs=@())
$ErrorActionPreference='Stop'
$out=$OutputDirectory
$null=New-Item -ItemType Directory -Force -Path $out
if(Test-Path "$out\$Trial.json"){throw "Used trial"}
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
 if(-not (Invoke-Debugger @{event='cpu.status'}).stepping){
  $null=Invoke-Debugger @{event='cpu.stepping'}
  Start-Sleep -Milliseconds 100
 }
 function Read-Range($at,$size){
  $r=Invoke-Debugger @{event='memory.read';address=$at;size=$size}
  return ,([Convert]::FromBase64String($r.base64))
 }
 function Get-Digest {
  [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData((Read-Range 0x08813574 176)))
 }
 function Read-Vector($bytes,$offset){
  foreach($k in 0,4,8){[BitConverter]::ToSingle($bytes,($offset+$k))}
 }
 $expected="D807B6D03CC207A14523D561BC7FF7B774E0E9D5969584D7817A1F16EBEB49AF"
 $actual=Get-Digest
 if($actual -ne $expected){throw "Build guard $actual"}

. "$PSScriptRoot/ElevationBlock.ps1"
 Assert-ExaBuild
 $original=Read-ExaBytes 0x08813574 176
 $new=New-ExaBlock $original
 $log=@()
 try {
  if($BundleDir){
   if(!$Test -or $Recycle -or $SeedStale){throw 'Use Test only with BundleDir'}
   & "$BundleDir/Invoke-ExaRotation.ps1" -Bundle -Apply -Port $Port
   if((Get-Digest) -ne (Get-ExaDigest $new)){throw 'Velocity mismatch'}
  }elseif($Test){Set-ExaBlock $original $new}
  if($SeedStale){
   if(!$Test -or $Recycle){throw 'Stale test requires patched normal allocation'}
   # Dedicated empty pool fixture. Plant a previous-generation marker in
   # an inactive record. Abort before any write on other allocations.
   $pool=Read-Range 0x094ecee0 32
   if([BitConverter]::ToUInt32($pool,0) -ne 0 -or
      [BitConverter]::ToUInt32($pool,4) -ne 1280 -or
      [BitConverter]::ToUInt32($pool,8) -ne 0 -or
      [BitConverter]::ToUInt32($pool,12) -ne 0x094ecef0 -or
      [BitConverter]::ToUInt32($pool,24) -ne 0){throw 'Expected empty pool'}
   $null=Invoke-Debugger @{event='memory.write_u32';address=0x094ecfac;value=1}
   if([BitConverter]::ToUInt32((Read-Range 0x094ecfac 4),0) -ne 1){throw 'Seed failed'}
  }
  for($i=0;$i -lt 240;$i++){
   if($Recycle){
    # Offline stress fixture only. Start each allocation search at slot 0.
    # Never alter a node, the free count or capacity.
    $pool=Read-Range 0x094ecee0 16
    if([BitConverter]::ToUInt32($pool,4) -ne 1280 -or
       [BitConverter]::ToUInt32($pool,12) -ne 0x094ecef0 -or
       [BitConverter]::ToUInt32($pool,8) -ge 1280){throw 'Different pool'}
    $null=Invoke-Debugger @{event='memory.write_u32';address=0x094ecee8;value=0}
   }
   $before=Invoke-Debugger @{event='cpu.status'}
   $dt=if($SampleUs.Count){$SampleUs[$i]-$before.us}else{$Interval}
   if($dt -lt 1 -or $dt -gt 34000){throw 'Invalid interval'}
   $null=Invoke-Debugger @{event='cpu.runUntilTime';relativeUs=$dt}
   $until=[datetime]::UtcNow.AddMilliseconds(600)
   do{Start-Sleep -Milliseconds 23;$after=Invoke-Debugger @{event='cpu.status'}}until($after.stepping -or [datetime]::UtcNow -gt $until)
   if(-not $after.stepping -or $after.us -le $before.us){throw 'step error'}
   $bytes=Read-Range 0x094e0000 0x20000
   $log+=[pscustomobject]@{us=$after.us;ram=[Convert]::ToBase64String($bytes)}
   if($i+1 -ge $Steps){break}
  }
 } finally {
  if($Test -and !$BundleDir){
   if(-not (Invoke-Debugger @{event='cpu.status'}).stepping){$null=Invoke-Debugger @{event='cpu.stepping'};Start-Sleep -Milliseconds 100}
   Set-ExaBlock $new $original
   if((Get-Digest) -ne $expected){throw 'restore failed'}
  }
 }
 if(!$log.Count){throw "No shot"}
 [pscustomobject]@{test=$Test.IsPresent;bundle=[bool]$BundleDir;recycle=$Recycle.IsPresent;stale=$SeedStale.IsPresent;rows=$log}|ConvertTo-Json -Depth 8|Set-Content "$out\$Trial.json"
 Write-Output "Captured $Trial"
} finally {$socket.Dispose();$deadline.Dispose()}
