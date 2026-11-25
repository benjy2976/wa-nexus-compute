param([switch]$LocalTools)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
& "$PSScriptRoot/validate.ps1"
if ($LocalTools) {
    Import-Module "$root/.nexus/tools/Pester/5.7.1/Pester.psd1" -Force
    Import-Module "$root/.nexus/tools/PSScriptAnalyzer/1.24.0/PSScriptAnalyzer.psd1" -Force
} else {
    Import-Module Pester -RequiredVersion 5.7.1
    Import-Module PSScriptAnalyzer -RequiredVersion 1.24.0
}
$results=Invoke-Pester "$root/tests" -PassThru
$issues=@(Invoke-ScriptAnalyzer -Path "$root/windows" -Recurse -Severity Error)
Import-Module "$root/windows/modules/Nexus.psm1" -Force
Write-NexusJson @{pester=@{total=$results.TotalCount;passed=$results.PassedCount;failed=$results.FailedCount};analyzerErrors=$issues.Count;at=[DateTime]::UtcNow.ToString('o')} "$root/.nexus/test-results.json"
if ($results.FailedCount -gt 0 -or $issues.Count -gt 0) { $issues | Format-Table; throw 'Tests or analyzer failed.' }
Write-Output 'PASS: Pester and PSScriptAnalyzer.'
