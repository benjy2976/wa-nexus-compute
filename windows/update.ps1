param([Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version,[Parameter(Mandatory)][ValidatePattern('^[a-fA-F0-9]{64}$')][string]$Sha256)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot/modules/Nexus.psm1" -Force

$c=Get-NexusConfig
$data=[IO.Path]::GetFullPath("$PSScriptRoot/../.nexus")
$engine=Split-Path ([IO.Path]::GetFullPath($c.executable)) -Parent
if ((Split-Path $engine -Parent) -ne $data -or (Split-Path $engine -Leaf) -notmatch '^engine(-\d+\.\d+\.\d+)?$') { throw 'Existing user installation: update via Ollama; NEXUS will not replace it.' }
$zip="$PSScriptRoot/../.nexus/update.zip"
Invoke-WebRequest -UseBasicParsing "https://github.com/ollama/ollama/releases/download/v$Version/ollama-windows-amd64.zip" -OutFile $zip
if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $Sha256) { throw 'Checksum mismatch.' }
$stage="$PSScriptRoot/../.nexus/engine-$Version"
if (Test-Path $stage) { throw 'Staging path exists; inspect before retrying.' }
Expand-Archive -LiteralPath $zip -DestinationPath $stage
Stop-NexusNode
$old=$c.executable
try {
    $c.executable=[IO.Path]::GetFullPath("$stage/ollama.exe")
    Write-NexusJson $c "$PSScriptRoot/../.nexus/config.json"
    Start-NexusNode
} catch {
    $c.executable=$old
    Write-NexusJson $c "$PSScriptRoot/../.nexus/config.json"
    Start-NexusNode
    throw
}
