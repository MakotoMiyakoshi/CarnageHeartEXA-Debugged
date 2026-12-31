param([Parameter(Mandatory)][string]$OutputDirectory,
 [Parameter(Mandatory)][ValidatePattern('^[a-z0-9]+$')][string]$Trial,
 [ValidateRange(1,65535)][int]$Port=43892,
 [ValidateRange(5,700)][int]$Duration=126,[switch]$Test)
$ErrorActionPreference='Stop'
$out=Join-Path $OutputDirectory $Trial
$null=New-Item -ItemType Directory -Path $out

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
 $records=[Collections.Generic.List[object]]::new()
 $pool=0x094ef3a0
 function Get-Pool {
  $bytes=Read-Range $pool (16+1280*464)
  if([BitConverter]::ToUInt32($bytes,4) -ne 1280 -or [BitConverter]::ToUInt32($bytes,12) -ne ($pool+16)){return $null}
  return ,$bytes
 }
 if(!(Get-Pool)){throw "No pool at start"}
 $installed=$false
 try {
  if($Test){Set-ExaBlock $original $new;$installed=$true}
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
 } finally {
  if(!(Invoke-Debugger @{event='cpu.status'}).stepping){
   $null=Invoke-Debugger @{event='cpu.stepping'}
   Start-Sleep -Milliseconds 150
  }
  if($installed){Set-ExaBlock $new $original}
 }
 Assert-ExaBuild
 if((Get-Digest) -ne $expected){throw 'restore failed'}
 $game=(Invoke-Debugger @{event='game.status'}).game
 [pscustomobject]@{id=$game.id;revision=$game.version;begin=$begin;ended=$status.us;released=(!$bytes);test=$Test.IsPresent;seconds=$Duration;records=$records}|ConvertTo-Json -Depth 5|Set-Content "$out/summary.json"
 Write-Output "$Trial $($records.Count) samples"
} finally {$socket.Dispose();$deadline.Dispose()}
