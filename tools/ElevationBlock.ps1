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
 # Age before integration, velocity W (unused by triple-vector math).
 Set-ExaWord 0x357c 0x8e2701a4
 Set-ExaWord 0x3580 0x45010026
 Set-ExaWord 0x3584 0x8e2900bc
 Set-ExaWord 0x35ac 0x340a0001
 Set-ExaWord 0x35b8 0x27a40020
 Set-ExaWord 0x35c8 0x27a60020
 # Select marker at age zero. Original speed comparison still runs.
 # Persist only in the below-floor path, using a likely delay slot.
 Set-ExaWord 0x35f4 0x0147480a
 Set-ExaWord 0x3600 0x55200005
 Set-ExaWord 0x3604 0xae2900bc
 [Array]::Copy($Original,0x3600-0x3574,$block,0x3608-0x3574,4)
 return ,$block
}
function Set-ExaBlock([byte[]]$From,[byte[]]$To){
 Assert-ExaBuild
 $pc=(Invoke-Debugger @{event='cpu.status'}).pc
 if(($pc -ge 0x08813574 -and $pc -lt 0x08813624) -or
    ($pc -ge 0x08812474 -and $pc -lt 0x08812580)){throw 'CPU inside patch site'}
 $digest='d807b6d03cc207a14523d561bc7ff7b774e0e9d5969584d7817a1f16ebeb49af'
 $applying=(Get-ExaDigest $From) -eq $digest
 $baseline=if($applying){$From}else{$To}
 $replacement=if($applying){$To}else{$From}
 if((Get-ExaDigest (New-ExaBlock $baseline)) -ne (Get-ExaDigest $replacement)){throw 'Bad patch pair'}
 if((Get-ExaDigest (Read-ExaBytes 0x08813574 176)) -ne (Get-ExaDigest $From)){throw 'Unexpected live code'}
 # Clear the private marker in the spawn template just before allocation.
 # This delay slot runs for every successful allocation in the guarded loop.
 $spawn=Read-ExaBytes 0x08812474 268
 $clear=[BitConverter]::GetBytes([int]0xafa000ac)
 if(!$applying){
  if([BitConverter]::ToInt32($spawn,32) -ne [int]0xafa000ac){throw 'Unexpected spawn patch'}
  [Array]::Clear($spawn,32,4)
 }
 if((Get-ExaDigest $spawn) -ne 'd5b80325dc2ebb5c511efc32e0b369b6679badbff4214e15bc3004af406a13d7'){throw 'Unexpected allocation path'}
 $old=[byte[]]::new(4)
 if(!$applying){$old,$clear=$clear,$old}
 function Write-ExaVerified([int]$Address,[byte[]]$Bytes){
  $null=Invoke-Debugger @{event='memory.write';address=$Address;base64=[Convert]::ToBase64String($Bytes)}
  if((Get-ExaDigest (Read-ExaBytes $Address $Bytes.Length)) -ne (Get-ExaDigest $Bytes)){throw 'Readback mismatch'}
 }
 try {
  Write-ExaVerified 0x08812494 $clear
  Write-ExaVerified 0x08813574 $To
 } catch {
  try {
   Write-ExaVerified 0x08813574 $From
   Write-ExaVerified 0x08812494 $old
  } catch {throw 'Rollback incomplete. Exit PPSSPP without saving.'}
  throw 'Patch write failed and was reverted'
 }
}
