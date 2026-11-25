param([switch]$Json)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot/modules/Nexus.psm1" -Force
$h=Get-NexusHardware
if ($Json) { $h | ConvertTo-Json -Depth 12 } else { $h | Format-List }
