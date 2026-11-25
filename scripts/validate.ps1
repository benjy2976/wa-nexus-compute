Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$failures=@()
$sources=@(Get-ChildItem "$root/windows","$root/scripts","$root/tests" -Recurse -Include *.ps1,*.psm1)
foreach ($file in $sources) {
    $tokens=$null; $errors=$null
    [Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$tokens,[ref]$errors) | Out-Null
    foreach ($err in $errors) { $failures+="$($file.Name): $($err.Message)" }
}
foreach ($file in Get-ChildItem "$root/profiles","$root/config" -Filter *.yaml) {
    try { Get-Content $file.FullName -Raw -Encoding UTF8 | ConvertFrom-Json | Out-Null } catch { $failures+="Invalid JSON-subset YAML: $($file.Name)" }
}
foreach ($file in Get-ChildItem "$root/node/schemas" -Filter *.json) {
    try { Get-Content $file.FullName -Raw -Encoding UTF8 | ConvertFrom-Json | Out-Null } catch { $failures+="Invalid JSON: $($file.Name)" }
}
$docs=@(Get-ChildItem $root -Filter *.md)+@(Get-ChildItem "$root/docs","$root/node","$root/gateway","$root/linux" -Recurse -Filter *.md)
foreach ($file in $docs) {
    $text=Get-Content $file.FullName -Raw -Encoding UTF8
    foreach ($match in [regex]::Matches($text,'\[[^\]]+\]\(([^\)]+)\)')) {
        $link=$match.Groups[1].Value
        if ($link -match '^(https?://|#)') { continue }
        $target=Join-Path $file.DirectoryName ($link -split '#')[0]
        if (!(Test-Path -LiteralPath $target)) { $failures+="Broken link: $($file.Name) -> $link" }
    }
}
if ($failures.Count) { throw ($failures -join "`n") }
Write-Output "PASS: $($sources.Count) PowerShell files, JSON/YAML subset and local documentation links."
