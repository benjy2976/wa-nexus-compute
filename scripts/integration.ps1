# Explicit opt-in: starts/stops the NEXUS-owned process on this workstation.
param([switch]$Run)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (!$Run) { throw 'Use -Run on an authorized Windows workstation.' }
$root=Split-Path $PSScriptRoot -Parent
Import-Module "$root/windows/modules/Nexus.psm1" -Force
$before=Read-NexusJson "$root/.nexus/owner.json"
$procBefore=Read-NexusJson "$root/.nexus/process.json"
$external=Invoke-RestMethod http://127.0.0.1:11434/api/version -TimeoutSec 5
Install-NexusNode -Profile auto -SkipModels -NonInteractive | Out-Null
$after=Read-NexusJson "$root/.nexus/owner.json"
$procAfter=Read-NexusJson "$root/.nexus/process.json"
if ($before.nodeId -ne $after.nodeId -or $procBefore.pid -ne $procAfter.pid) { throw 'Idempotence failed.' }
$c=Get-NexusConfig
$reply=Invoke-NexusApi '/v1/chat/completions' @{model=$c.model;messages=@(@{role='user';content='Responde solo: HOLA'});stream=$false;max_tokens=128;reasoning_effort='none'} POST
if (!$reply.choices[0].message.content) { throw 'Empty OpenAI-compatible response.' }
$server=Get-NexusOwnedProcess
$children=@(Get-CimInstance Win32_Process -Filter "ParentProcessId=$($server.Id)" | Select-Object -ExpandProperty ProcessId)
Stop-NexusNode
foreach ($childId in $children) { if (Get-Process -Id $childId -ErrorAction SilentlyContinue) { throw 'Managed child survived stop.' } }
$closed=$false
try { Invoke-NexusApi '/api/version' -TimeoutSec 2 | Out-Null } catch { $closed=$true }
if (!$closed) { throw 'Managed API still accepts requests after stop.' }
$still=Invoke-RestMethod http://127.0.0.1:11434/api/version -TimeoutSec 5
if ($external.version -ne $still.version) { throw 'External service changed.' }
Start-NexusNode | Out-Null
if (!(Get-NexusOwnedProcess)) { throw 'Restart did not preserve verifiable process ownership.' }
& "$root/windows/uninstall.ps1" -WhatIf
$result=@{at=[DateTime]::UtcNow.ToString('o');idempotence=$true;openaiApi=$true;stop=$true;childrenStopped=$true;externalPreserved=$true;restart=$true;uninstallWhatIf=$true}
Write-NexusJson $result "$root/.nexus/integration.json"
$result | ConvertTo-Json
