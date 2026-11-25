Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot/modules/Nexus.psm1" -Force

$marker="$PSScriptRoot/../.nexus/serve.json"
if (!(Test-Path $marker)) { Write-Output 'No NEXUS-managed Serve endpoint.'; return }
$m=Read-NexusJson $marker
$raw=tailscale serve status --json
if ($LASTEXITCODE -ne 0) { throw 'Cannot inspect Serve.' }
$canonical=($raw | ConvertFrom-Json | ConvertTo-Json -Depth 30 -Compress)
if ($canonical -cne $m.configuration) { throw 'Serve configuration changed; refusing to remove a potentially unmanaged endpoint. Inspect manually.' }
tailscale serve --https=8443 off
if ($LASTEXITCODE -ne 0) { throw 'Disconnect failed.' }
Remove-Item -LiteralPath $marker
