# PowerShell 7. The caller supplies a paused, isolated PPSSPP debugger.
function Read-ExaBytes([int]$Address,[int]$Length){
 $r=Invoke-Debugger @{event='memory.read';address=$Address;size=$Length}
 $data=[Convert]::FromBase64String($r.base64)
 if($data.Length -ne $Length){throw 'Short read'}
 return ,$data
}
function Get-ExaDigest([byte[]]$Data){
 [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($Data))
}
function Assert-ExaBuild {
 $g=(Invoke-Debugger @{event='game.status'}).game
 if($g.id -ne 'ULJM05698' -or $g.version -ne '1.01'){throw 'Unsupported game'}
 if(!(Invoke-Debugger @{event='cpu.status'}).stepping){throw 'Pause required'}
 foreach($entry in @(
  @(0x08b53c00,28,'cc04db63410fddccbc06f8bb6e21ec747bc5658d015b0bc0e6676efae518c4d3'),
  @(0x08b53d08,32,'27baa3bfef0daa0b6970416785dfd497732f837ac2f878b301b0dd2aebdca2de'),
  @(0x08b53dd0,48,'6cabcb3faa8586b4589c4803c6e327483d601f08ba7ddf7a23e065447833d128')
 )){
  if((Get-ExaDigest (Read-ExaBytes $entry[0] $entry[1])) -ne $entry[2]){throw 'Unexpected vector helper'}
 }
}
function New-ExaBlock([byte[]]$Original){
 if((Get-ExaDigest $Original) -ne 'd807b6d03cc207a14523d561bc7ff7b774e0e9d5969584d7817a1f16ebeb49af'){throw 'Patch site mismatch or already patched'}
 $block=$Original.Clone()
 function Set-ExaWord([int]$Offset,[int]$Value){
  [BitConverter]::GetBytes($Value).CopyTo($block,($Offset-0x3574))
 }
 # Load 0.75. Non-drag path now enters at the existing time-step reload.
 Set-ExaWord 0x357c 0x3c043f40
 Set-ExaWord 0x3580 0x45010026
 Set-ExaWord 0x3584 0x44847800
 # Read launch Y from the first matrix. Pass the temporary directly.
 Set-ExaWord 0x35ac 0xc6300054
 Set-ExaWord 0x35b8 0x27a40020
 Set-ExaWord 0x35c8 0x27a60020
 # Skip only the speed floor when launch Y squared exceeds 3/4.
 Set-ExaWord 0x35cc 0x46108402
 Set-ExaWord 0x35d0 0x4610783c
 Set-ExaWord 0x35d4 0x45010010
 # Relocate local arithmetic intact. Checked leaf helpers preserve a0/a1
 # and the normalization helper preserves f12 in this particular build.
 [Array]::Copy($Original,0x35cc-0x3574,$block,0x35d8-0x3574,40)
 Set-ExaWord 0x3600 0x45010005
 foreach($move in @(@(0x35fc,0x3604),@(0x3600,0x3608))){
  [Array]::Copy($Original,($move[0]-0x3574),$block,($move[1]-0x3574),4)
 }
 return ,$block
}
function Set-ExaBlock([byte[]]$From,[byte[]]$To){
 Assert-ExaBuild
 if((Get-ExaDigest (Read-ExaBytes 0x08813574 176)) -ne (Get-ExaDigest $From)){throw 'Unexpected live code'}
 $pc=(Invoke-Debugger @{event='cpu.status'}).pc
 if($pc -ge 0x08813574 -and $pc -lt 0x08813624){throw 'CPU inside patch site'}
 $null=Invoke-Debugger @{event='memory.write';address=0x08813574;base64=[Convert]::ToBase64String($To)}
 if((Get-ExaDigest (Read-ExaBytes 0x08813574 176)) -ne (Get-ExaDigest $To)){throw 'Verification failed. Exit without saving.'}
}

