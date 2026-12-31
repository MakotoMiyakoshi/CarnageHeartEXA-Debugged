param(
    [Parameter(Mandatory)][string]$OutputDirectory,
    [Parameter(Mandatory)][ValidatePattern('^[a-z0-9]+$')][string]$Trial,
    [string[]]$Buttons = @(),
    [ValidateRange(1,65535)][int]$Port = 43892,
    [ValidateRange(1,1000)][int]$CaptureSteps = 44,
    [ValidateRange(0,999)][int]$RamFirst = 15
)
$ErrorActionPreference='Stop'
if ($RamFirst -ge $CaptureSteps) { throw 'Capture must contain at least one memory sample' }
$null = New-Item -Path $OutputDirectory -ItemType Directory -Force
if (Get-ChildItem -LiteralPath $OutputDirectory -File -Filter "$Trial-*") {
    throw "Choose a fresh output directory or trial identifier for $Trial"
}
$Frames = 6
$SettleMs = 400
$socket=[Net.WebSockets.ClientWebSocket]::new()
$socket.Options.AddSubProtocol('debugger.ppsspp.org')
$deadline=[Threading.CancellationTokenSource]::new(1800000)
function Invoke-Debugger([hashtable]$Request) {
 $Request.ticket=[guid]::NewGuid().ToString('N')
 $bytes=[Text.Encoding]::UTF8.GetBytes(($Request|ConvertTo-Json -Compress))
 $null=$socket.SendAsync([ArraySegment[byte]]::new($bytes),[Net.WebSockets.WebSocketMessageType]::Text,$true,$deadline.Token).GetAwaiter().GetResult()
 $buffer=[byte[]]::new(1048576)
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
 if($Buttons.Count -and (Invoke-Debugger @{event='cpu.status'}).stepping){
  $null=Invoke-Debugger @{event='cpu.resume'}
  Start-Sleep -Milliseconds 100
 }
 foreach($button in $Buttons){
  $null=Invoke-Debugger @{event='input.buttons.press';button=$button;duration=$Frames}
  Start-Sleep -Milliseconds $SettleMs
 }
 if(-not (Invoke-Debugger @{event='cpu.status'}).stepping){
  $null=Invoke-Debugger @{event='cpu.stepping'}
  Start-Sleep -Milliseconds 100
 }
 for($i=0;$i -lt $CaptureSteps;$i++){
  $before=Invoke-Debugger @{event='cpu.status'}
  $null=Invoke-Debugger @{event='cpu.runUntilTime';relativeUs=33333}
  $until=[DateTime]::UtcNow.AddMilliseconds(280)
  do {Start-Sleep -Milliseconds 18; $after=Invoke-Debugger @{event='cpu.status'}}
  until(($after.stepping -and $after.us -gt $before.us) -or [DateTime]::UtcNow -ge $until)
  if(-not $after.stepping -or $after.us -le $before.us){
    $null=Invoke-Debugger @{event="cpu.stepping"};Start-Sleep -Milliseconds 100; $after=Invoke-Debugger @{event="cpu.status"};if(-not $after.stepping -or $after.us -le $before.us){throw "step failed"}
  }
  if($i -ge $RamFirst){
   $path=Join-Path $OutputDirectory "$Trial-$i.gz"
   $file=[IO.File]::Open($path,'CreateNew')
   $zip=[IO.Compression.GZipStream]::new($file,[IO.Compression.CompressionLevel]::Fastest)
   try {
    foreach($range in @(@(0x94e0000,0x40000),@(0x965f8b0,0xc000),@(0x96aed00,0x1800),@(0x96d8010,0xc000),@(0x9716840,0x1800),@(0x973abc0,0xc000),@(0x9779500,0x1800),@(0x979d8e0,0xc000),@(0x97d0340,0x1800),@(0x97f0910,0xc000),@(0x9823380,0x1800),@(0x9843980,0xc000),@(0x9876400,0x1800))){
     $ram=Invoke-Debugger @{event='memory.read';address=$range[0];size=$range[1]}
     $bytes=[Convert]::FromBase64String($ram.base64)
     if($bytes.Length -ne $range[1]){throw 'Incomplete capture'}
     $zip.Write($bytes,0,$bytes.Length)
    }
   } finally {$zip.Dispose();$file.Dispose()}
   "$i $($after.us)" | Add-Content "$OutputDirectory\$Trial-times.txt"
  }
 }
} finally {$socket.Dispose();$deadline.Dispose()}


