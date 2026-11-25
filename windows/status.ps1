Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot/modules/Nexus.psm1" -Force
Get-NexusStatus | ConvertTo-Json -Depth 20
