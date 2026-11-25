# Lightweight complementary preflight. Gitleaks in CI remains authoritative.
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$paths=@(& git -C $root ls-files --cached)
if ($LASTEXITCODE -ne 0) { throw 'Git inventory failed.' }
$bad=@()
$patterns=@('-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----','\bgh[pousr]_[A-Za-z0-9]{30,}\b','\bsk-[A-Za-z0-9_-]{30,}\b','\btskey-[A-Za-z0-9_-]{20,}\b','\bAKIA[A-Z0-9]{16}\b')
foreach ($path in $paths) {
    if ($path -match '(^|/)(\.nexus|\.env)(/|$)|\.(exe|zip|gguf|log)$') { $bad+=$path; continue }
    $content=Get-Content -LiteralPath (Join-Path $root $path) -Raw -Encoding UTF8
    foreach ($pattern in $patterns) { if ($content -match $pattern) { $bad+=$path } }
}
if ($bad.Count) { throw ('Potential secret/private artifact in: '+(($bad | Select-Object -Unique) -join ', ')) }
Write-Output "PASS: $($paths.Count) tracked/staged files; no recognized credential pattern or private artifact. This is not exhaustive."
