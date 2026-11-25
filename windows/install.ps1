[CmdletBinding()]
param([string]$Profile='auto',[switch]$DryRun,[switch]$SkipModels,[switch]$NonInteractive,[string]$Version='0.40.18')
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot/modules/Nexus.psm1" -Force
Install-NexusNode @PSBoundParameters
