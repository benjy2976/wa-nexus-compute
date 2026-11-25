# Export only a deliberate allowlist; never copy raw private telemetry into Git.
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
Import-Module "$root/windows/modules/Nexus.psm1" -Force
$runs=@()
foreach ($file in Get-ChildItem "$root/.nexus/benchmarks" -Filter *.json) {
    $r=Read-NexusJson $file.FullName
    if ($r.PSObject.Properties.Name -notcontains 'telemetryVersion' -or $r.telemetryVersion -ne 2) { continue }
    $memory=@($r.samples | ForEach-Object { ($_.ollamaProcesses | Measure-Object WorkingSet64 -Sum).Sum })
    $gpuUsed=@($r.samples | ForEach-Object { $_.gpu | ForEach-Object { $_.vramMiB-$_.freeMiB } })
    $runs+=[ordered]@{
        at=$r.at;telemetryVersion=2;model=$r.model;digest=$r.digest;engine=$r.engine;context=$r.context;concurrency=$r.concurrency
        results=@($r.results | Select-Object case,context,loadMs,ttftMs,firstEventMs,totalMs,tokens,tokensPerSecond,jsonValid,instructionPass,toolPass,reviewRequired,error)
        loadedVramBytes=@($r.loadedAfter | ForEach-Object { $_.size_vram })
        maxSampledOllamaWorkingSetBytes=($memory | Measure-Object -Maximum).Maximum
        maxSampledDeviceVramUsedMiB=($gpuUsed | Measure-Object -Maximum).Maximum
    }
}
$summary=@{hardware=@{cpu='Ryzen 7 5800X';ramGiB=48;gpu='RTX 3060';vramGiB=12;driver='617.42'};runs=$runs;notes=@('Working set includes all Ollama processes. GPU memory includes desktop and other applications.','Sampled maxima are not exact peaks. No hostname, UUID, address, prompt or response is exported.','Open-ended semantic quality requires human review.')}
Write-NexusJson $summary "$root/benchmarks/reference-2026-11-24.json"
$lines=@('# Mediciones reales: estación de referencia','', 'Ryzen 7 5800X, 48 GiB RAM, RTX 3060 12 GiB, driver 617.42. Ollama 0.40.18; Qwen3.5 9B Q4_K_M; contexto 2048.','', '| Concurrencia | Casos | Tokens/s mín–máx | VRAM modelo GiB | Máx. RAM Ollama GiB | Máx. VRAM dispositivo GiB |','|---:|---:|---:|---:|---:|---:|')
foreach ($r in $runs) {
    $stats=$r.results | Measure-Object tokensPerSecond -Minimum -Maximum
    $vram=($r.loadedVramBytes | Measure-Object -Maximum).Maximum/1GB
    $lines+="| $($r.concurrency) | $($r.results.Count) | $([Math]::Round($stats.Minimum,2))–$([Math]::Round($stats.Maximum,2)) | $([Math]::Round($vram,2)) | $([Math]::Round($r.maxSampledOllamaWorkingSetBytes/1GB,2)) | $([Math]::Round($r.maxSampledDeviceVramUsedMiB/1024,2)) |"
}
$rows=@($runs | ForEach-Object { $_.results })
$errors=@($rows | Where-Object { $_.error }).Count
$jsonChecks=@($rows | Where-Object { $null -ne $_.jsonValid })
$instructionChecks=@($rows | Where-Object { $null -ne $_.instructionPass })
$toolChecks=@($rows | Where-Object { $null -ne $_.toolPass })
$lines+=@('', "Requests: $($rows.Count); errores: $errors. JSON: $(@($jsonChecks | Where-Object jsonValid).Count)/$($jsonChecks.Count); instrucciones: $(@($instructionChecks | Where-Object instructionPass).Count)/$($instructionChecks.Count); herramientas: $(@($toolChecks | Where-Object toolPass).Count)/$($toolChecks.Count).", '', 'Datos exactos de carga, TTFT y respuesta por caso en [JSON saneado](reference-2026-11-24.json). Casos abiertos pendientes de revisión semántica. No se ejecutan herramientas.', '', 'No son límites duros ni picos exactos: RAM incluye procesos Ollama y llama-server externos; VRAM incluye escritorio. Una muestra cada ~300 ms puede perder picos. Se excluyeron mediciones preliminares que no incluían RAM de llama-server.')
$lines | Set-Content "$root/benchmarks/README.md" -Encoding UTF8
