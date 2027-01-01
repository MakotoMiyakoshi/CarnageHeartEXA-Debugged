param(
    [Parameter(Mandatory)][string]$OutputDirectory,
    [Parameter(Mandatory)][ValidatePattern('^[a-z0-9]+$')][string]$Trial,
    [string[]]$Buttons = @(),
    [ValidateRange(1,65535)][int]$Port = 43892,
    [ValidateRange(1,1000)][int]$CaptureSteps = 44,
    [ValidateRange(0,999)][int]$RamFirst = 15, [ValidateRange(0,2)][double]$OffsetX=0, [ValidateSet(33000,33367)][int]$Interval=33000, [long[]]$SampleUs=@(), [switch]$Discover, [ValidateRange(1000,5000000)][int]$StepUs, [int]$ExtraBase, [int]$ExtraSize, [ValidateSet("lock","override","direct","reset")][string]$Rotation, [ValidateSet(10000,100000)][int]$TickUs=100000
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
function Send-Request([hashtable]$Request) {
 $Request.ticket=[guid]::NewGuid().ToString('N')
 $bytes=[Text.Encoding]::UTF8.GetBytes(($Request|ConvertTo-Json -Compress))
 $null=$socket.SendAsync([ArraySegment[byte]]::new($bytes),[Net.WebSockets.WebSocketMessageType]::Text,$true,$deadline.Token).GetAwaiter().GetResult()
 return $Request.ticket
}
function Invoke-Debugger([hashtable]$Request) {
 $ticket=Send-Request $Request
 Receive-Reply $ticket
}
$buffer=[byte[]]::new(524288)
function Receive-Reply($ticket) {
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
 } until ($reply.ticket -eq $ticket)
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
 if($SampleUs.Count -and ($SampleUs.Count -ne $CaptureSteps -or $OffsetX -or $RamFirst)){throw 'Invalid absolute schedule'}
 if($Discover){
  if($OffsetX){throw 'Fixed offset requires the original fixture'}
  $path=Join-Path $OutputDirectory "$Trial-layout.bin"
  $r=Invoke-Debugger @{event='memory.read';address=0x9400000;size=0x620000}
  [IO.File]::WriteAllBytes($path,[Convert]::FromBase64String($r.base64))
  $json=python -B "$PSScriptRoot/locate_battle.py" $path
  if($LASTEXITCODE){throw 'Layout not located'}
  $layout=$json|ConvertFrom-Json
  $ranges=,@($layout.pool,0x91010)
  foreach($pair in $layout.units){$ranges+=@(@($pair[0],0xc000),@($pair[1],0x1800))}
  if($ExtraSize){$ranges+=,@($ExtraBase,$ExtraSize)}
  ConvertTo-Json -InputObject $ranges -Compress|Set-Content "$OutputDirectory/$Trial-ranges.json"
 }
 $shifted=$false
 for($i=0;$i -lt $CaptureSteps;$i++){
  if($Rotation -and $i -ge 4){
   $StepUs=$TickUs
   if($i -eq 4 -or ($i -eq 7 -and $Rotation -eq 'reset')){
    $a=0x096d1b60
    $g=(Invoke-Debugger @{event='game.status'}).game
    $cpu=Invoke-Debugger @{event='cpu.status'}
    if(!$Discover -or $layout.units.Count -ne 6 -or $layout.units[0][0] -ne $a -or
       !$cpu.stepping -or $g.id -ne 'ULJM05698' -or $g.version -ne '1.01' -or
       ($i -eq 4 -and $cpu.us -ne 188102012)){throw 'Fixture mismatch'}
    function Set-TrialField([int]$off,[int]$value){
     $null=Invoke-Debugger @{event='memory.write';address=($a+$off);base64=[Convert]::ToBase64String([BitConverter]::GetBytes($value))}
    }
    if($i -eq 4){
     foreach($off in 0x9f74,0x9f78,0xb118,0xb120,0xb124){
      $r=Invoke-Debugger @{event='memory.read';address=($a+$off);size=4}
      if([BitConverter]::ToInt32([Convert]::FromBase64String($r.base64),0) -ne (-[int]($off -lt 0xb118))){throw 'State mismatch'}
     }
     Set-TrialField 0x9f74 (4-[int]($Rotation -eq 'direct'))
     if($Rotation -in 'override','reset'){Set-TrialField 0x9f78 3}
     Set-TrialField 0xb118 1
    }else{Set-TrialField 0x9f78 -1}
   }
  }
  if($OffsetX -ne 0 -and !$shifted){
   $node=0x094ed040+7*464
   $read=Invoke-Debugger @{event='memory.read';address=($node-16);size=464}
   $data=[Convert]::FromBase64String($read.base64)
   if([BitConverter]::ToUInt32($data,8) -eq 1 -and
      [BitConverter]::ToUInt32($data,408) -eq 13 -and
      [BitConverter]::ToUInt32($data,436) -eq 0 -and
      [math]::Abs([BitConverter]::ToSingle($data,40)+30.64283) -lt .0001){
    $game=(Invoke-Debugger @{event='game.status'}).game
    if($game.id -ne 'ULJM05698' -or $game.version -ne '1.01' -or
       !(Invoke-Debugger @{event='cpu.status'}).stepping){throw 'Wrong target'}
    $x=[BitConverter]::ToSingle($data,32)
    foreach($at in 32,96,160){
     if([BitConverter]::ToSingle($data,$at) -ne $x -or [math]::Abs($x-21.688074) -gt .0001){throw 'Shot mismatch'}
    }
    $value=[Convert]::ToBase64String([BitConverter]::GetBytes([single]($x+$OffsetX)))
    foreach($at in 16,80,144){
     $null=Invoke-Debugger @{event='memory.write';address=($node+$at);base64=$value}
    }
    "$i $OffsetX" |Set-Content "$OutputDirectory\$Trial-intervention.txt"
    $shifted=$true
   }
  }
  $before=Invoke-Debugger @{event='cpu.status'}
  $delay=if($SampleUs.Count){$SampleUs[$i]-$before.us}elseif($StepUs){$StepUs}else{$Interval}
  if($delay -lt 1 -or $delay -gt 5000000){throw 'Invalid delay'}
  $null=Invoke-Debugger @{event='cpu.runUntilTime';relativeUs=$delay}
  $until=[DateTime]::UtcNow.AddMilliseconds(280+$delay/500)
  do {Start-Sleep -Milliseconds 18; $after=Invoke-Debugger @{event='cpu.status'}}
  until(($after.stepping -and $after.us -gt $before.us) -or [DateTime]::UtcNow -ge $until)
  if(-not $after.stepping -or $after.us -le $before.us){
    $null=Invoke-Debugger @{event="cpu.stepping"};Start-Sleep -Milliseconds 100; $after=Invoke-Debugger @{event="cpu.status"};if(-not $after.stepping -or $after.us -le $before.us){throw "step failed"}
  }
  if($SampleUs.Count -and [math]::Abs([long]$after.us-$SampleUs[$i]) -gt 200){throw "Timing mismatch $($after.us) vs $($SampleUs[$i])"}
  if($i -ge $RamFirst){
   $path=Join-Path $OutputDirectory "$Trial-$i.gz"
   $file=[IO.File]::Open($path,'CreateNew')
   $zip=[IO.Compression.GZipStream]::new($file,[IO.Compression.CompressionLevel]::Fastest)
   try {
    if(!$Discover){$ranges=@(@(0x94ed020,0x91010),@(0x965f9f0,0xc000),@(0x96aee40,0x1800),@(0x96d8150,0xc000),@(0x97162c0,0x1800),@(0x97400b0,0xc000),@(0x977e300,0x1800),@(0x97a81b0,0xc000),@(0x97e6400,0x1800),@(0x9810270,0xc000),@(0x984e4c0,0x1800),@(0x9878370,0xc000),@(0x98b65c0,0x1800))}
    $tickets=foreach($range in $ranges){Send-Request @{event='memory.read';address=$range[0];size=$range[1]}}
    $index=0
    foreach($range in $ranges){
     $ram=Receive-Reply $tickets[$index]
     $index++
     $bytes=[Convert]::FromBase64String($ram.base64)
     if($bytes.Length -ne $range[1]){throw 'Incomplete capture'}
     $zip.Write($bytes,0,$bytes.Length)
    }
   } finally {$zip.Dispose();$file.Dispose()}
   "$i $($after.us)" | Add-Content "$OutputDirectory\$Trial-times.txt"
  }
 }
} finally {$socket.Dispose();$deadline.Dispose()}
