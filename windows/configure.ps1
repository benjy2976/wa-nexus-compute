[CmdletBinding()]
param([ValidateRange(512,32768)][int]$Context=2048,[ValidateRange(1,4)][int]$Parallel=1,[ValidatePattern('^\d{1,3}[sm]$')][string]$KeepAlive='60s',[string]$Model,[switch]$EnableAutoStart,[switch]$DisableAutoStart)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot/modules/Nexus.psm1" -Force

$c=Get-NexusConfig
$c.context=$Context; $c.parallel=$Parallel; $c.keepAlive=$KeepAlive
if ($Model) { Assert-NexusModel $Model; $c.model=$Model }
Write-NexusJson $c "$PSScriptRoot/../.nexus/config.json"
$startup=Join-Path ([Environment]::GetFolderPath('Startup')) 'NexusCompute.cmd'
if ($EnableAutoStart -and $DisableAutoStart) { throw 'Choose only one autostart action.' }
if ($EnableAutoStart) {
    if (Test-Path $startup) { throw 'Startup entry exists; inspect it before replacing.' }
    "@rem NEXUS-COMPUTE owned entry`r`npowershell.exe -NoProfile -ExecutionPolicy RemoteSigned -WindowStyle Hidden -File `"$PSScriptRoot\start.ps1`"" | Set-Content -LiteralPath $startup -Encoding ASCII
}
if ($DisableAutoStart -and (Test-Path $startup)) {
    if ((Get-Content $startup -First 1) -ne '@rem NEXUS-COMPUTE owned entry') { throw 'Unmanaged startup entry.' }
    Remove-Item -LiteralPath $startup
}
Write-Output 'Saved. Restart the managed node to apply resource settings.'
