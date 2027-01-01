#Requires -Version 7.2
[CmdletBinding()]
param([ValidateRange(1,65535)][int]$Port=43892,[switch]$Apply)
$ErrorActionPreference='Stop'
& "$PSScriptRoot/Invoke-ExaAabb.ps1" -Port $Port -IncludeElevation -Apply:$Apply
