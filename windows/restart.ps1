Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot/modules/Nexus.psm1" -Force
Stop-NexusNode
Start-NexusNode
