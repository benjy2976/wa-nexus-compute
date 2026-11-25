[CmdletBinding(SupportsShouldProcess)]
param([ValidateSet('list','show','pull','remove','unload')][string]$Action='list',[string]$Model,[ValidateRange(1,500)][int]$EstimatedGiB=20)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot/modules/Nexus.psm1" -Force

if ($Action -eq 'list') { Invoke-NexusApi '/api/tags'; return }
Assert-NexusModel $Model
if ($Action -eq 'show') { Invoke-NexusApi '/api/show' @{model=$Model} POST; return }
if ($Action -eq 'pull') {
    $c=Get-NexusConfig
    $drive=New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($c.modelsPath))
    if ($drive.AvailableFreeSpace -lt ($EstimatedGiB+5)*1GB) { throw 'Insufficient space on model drive.' }
    if ($PSCmdlet.ShouldProcess($Model,'Download model into configured model store')) { Invoke-NexusApi '/api/pull' @{model=$Model;stream=$false} POST 7200 }
}
if ($Action -eq 'remove' -and $PSCmdlet.ShouldProcess($Model,'Delete model (possibly shared with an existing Ollama installation)')) { Invoke-NexusApi '/api/delete' @{model=$Model} DELETE }
if ($Action -eq 'unload') { Invoke-NexusApi '/api/generate' @{model=$Model;keep_alive=0;stream=$false} POST }
