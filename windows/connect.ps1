[CmdletBinding()]
param([Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9.-]+$')][string]$CentralHost,[switch]$EnableServe,[switch]$AclReviewed)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot/modules/Nexus.psm1" -Force

$ts=Get-Command tailscale -ErrorAction Stop
& $ts.Source ping --c 1 --timeout 5s $CentralHost
if ($LASTEXITCODE -ne 0) { throw 'Central host unreachable over Tailscale.' }
$status=& $ts.Source serve status --json
if ($LASTEXITCODE -ne 0) { throw 'Cannot inspect Serve configuration.' }
if (!$EnableServe) { Write-Output 'Reachability checked. No endpoint exposed. Review grants before -EnableServe -AclReviewed.'; return }
if (!$AclReviewed) { throw 'Explicit -AclReviewed required: allow only the authorized gateway identity on port 8443.' }
$parsed=$status | ConvertFrom-Json
if (@($parsed.PSObject.Properties).Count -gt 0) { throw 'Existing Serve configuration found; refusing to overwrite shared configuration.' }
$c=Get-NexusConfig
if (!(Get-NexusOwnedProcess)) { throw 'Start the managed node first.' }
& $ts.Source serve --bg --https=8443 "http://127.0.0.1:$($c.port)"
if ($LASTEXITCODE -ne 0) { throw 'Serve failed; inspect tailscale serve status.' }
$newStatus=& $ts.Source serve status --json
if ($LASTEXITCODE -ne 0) {
    & $ts.Source serve --https=8443 off
    throw 'Cannot record Serve ownership; requested removal of the newly created endpoint.'
}
$canonical=($newStatus | ConvertFrom-Json | ConvertTo-Json -Depth 30 -Compress)
Write-NexusJson @{port=8443;target="http://127.0.0.1:$($c.port)";configuration=$canonical;createdAt=[DateTime]::UtcNow.ToString('o')} "$PSScriptRoot/../.nexus/serve.json"
