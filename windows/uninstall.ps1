[CmdletBinding(SupportsShouldProcess,ConfirmImpact='High')]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot/modules/Nexus.psm1" -Force

$target=[IO.Path]::GetFullPath("$PSScriptRoot/../.nexus")
$root=[IO.Path]::GetFullPath("$PSScriptRoot/..")
if ((Split-Path $target -Parent) -ne $root -or (Split-Path $target -Leaf) -ne '.nexus') { throw 'Unsafe uninstall path.' }
if ((Get-Item -LiteralPath $target).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'State directory cannot be a reparse point.' }
if (!(Test-Path "$target/owner.json")) { throw 'No ownership marker.' }
if ((Read-NexusJson "$target/owner.json").project -ne 'nexus-compute') { throw 'Invalid ownership marker.' }
$links=@(Get-ChildItem -LiteralPath $target -Recurse -Force | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint })
if ($links.Count) { throw 'Refusing recursive deletion with reparse points.' }
if ($PSCmdlet.ShouldProcess($target,'Remove only NEXUS state, managed engine and private models')) {
    if (Test-Path "$target/lan.json") { & "$PSScriptRoot/lan.ps1" -Action Disable }
    & "$PSScriptRoot/disconnect.ps1"
    Stop-NexusNode
    & "$PSScriptRoot/configure.ps1" -DisableAutoStart
    Remove-Item -LiteralPath $target -Recurse -Force
}
