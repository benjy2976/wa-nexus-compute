[CmdletBinding()]
param([string]$Model,[ValidateRange(1,5)][int]$Repetitions=1,[ValidateRange(1,4)][int]$Concurrency=1,[switch]$AllowLowMemory)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
Import-Module "$PSScriptRoot/modules/Nexus.psm1" -Force
$c=Get-NexusConfig
if (!$Model) { $Model=$c.model }
Assert-NexusModel $Model
$gpu=@(Get-NexusGpu)
$loaded=@((Invoke-NexusApi '/api/ps').models)
$modelInfo=@((Invoke-NexusApi '/api/tags').models | Where-Object name -eq $Model)
if (!$modelInfo.Count) { throw 'Model is not installed.' }
if (!$AllowLowMemory -and $gpu.Count -and @($loaded | ForEach-Object { $_.name }) -notcontains $Model -and ($gpu | Measure-Object freeMiB -Maximum).Maximum -lt ($modelInfo[0].size/1MB+2048)) {
    throw 'Insufficient free VRAM including advisory 2 GiB reserve. Close GPU applications, select a smaller model or explicitly use -AllowLowMemory for CPU offload.'
}
$cases=@(
    @{id='clasificacion';prompt='Clasifica: automatizar facturas. Devuelve solo JSON con categoria igual a automatizacion.';format='json';key='categoria';expected='automatizacion'},
    @{id='priorizacion';prompt='Prioriza reparar una fuga de datos frente a cambiar un logo. Responde solo SEGURIDAD.';expected='SEGURIDAD'},
    @{id='resumen';prompt='Resume en una frase: El equipo termino la API. Falta documentar. La entrega es el viernes.'},
    @{id='tareas';prompt='Extrae tareas de: Ana debe probar la API y Luis redactar el manual. Devuelve JSON con tareas como lista de dos objetos con responsable y tarea.';format='json';key='tareas'},
    @{id='planificacion';prompt='Escribe tres pasos numerados para probar una API local sin exponerla a Internet.'},
    @{id='documentacion';prompt='Explica en dos frases para un manual que localhost solo permite conexiones locales.'},
    @{id='herramientas';prompt='Consulta el estado del nodo de nombre laboratorio usando la herramienta estado_nodo.';tools=@(@{type='function';function=@{name='estado_nodo';description='Consulta estado de un nodo';parameters=@{type='object';properties=@{nombre=@{type='string'}};required=@('nombre')}}})}
)
# Each worker records NDJSON arrival times. TTFT means first visible content token;
# thinking tokens and tool-only responses are reported separately, never fabricated.
$worker={
    param($Port,$ModelName,$Context,$Case,$KeepAlive)
    Set-StrictMode -Off
    $ErrorActionPreference='Stop'
    $body=@{model=$ModelName;stream=$true;think=$false;messages=@(@{role='user';content=$Case.prompt});keep_alive=$KeepAlive;options=@{num_ctx=$Context;num_predict=192;temperature=0;seed=42}}
    if ($Case.ContainsKey('format')) { $body.format=$Case.format }
    if ($Case.ContainsKey('tools')) { $body.tools=$Case.tools }
    $watch=[Diagnostics.Stopwatch]::StartNew()
    $ttft=$null; $firstEvent=$null; $content=''; $calls=@(); $final=$null
    $request=[Net.HttpWebRequest]::Create("http://127.0.0.1:$Port/api/chat")
    $request.Method='POST'; $request.ContentType='application/json'; $request.Timeout=300000; $request.ReadWriteTimeout=300000
    $bytes=[Text.Encoding]::UTF8.GetBytes(($body | ConvertTo-Json -Depth 20 -Compress))
    $request.ContentLength=$bytes.Length
    $response=$null; $reader=$null
    try {
        $stream=$request.GetRequestStream(); $stream.Write($bytes,0,$bytes.Length); $stream.Dispose()
        $response=$request.GetResponse(); $reader=New-Object IO.StreamReader ($response.GetResponseStream())
        while ($null -ne ($line=$reader.ReadLine())) {
            if (!$line) { continue }
            $chunk=$line | ConvertFrom-Json
            if ($chunk.PSObject.Properties.Name -contains 'error') { throw $chunk.error }
            if ($null -eq $firstEvent) { $firstEvent=$watch.Elapsed.TotalMilliseconds }
            if ($chunk.message.content) {
                if ($null -eq $ttft) { $ttft=$watch.Elapsed.TotalMilliseconds }
                $content+=$chunk.message.content
            }
            if ($chunk.message.tool_calls) { $calls+=@($chunk.message.tool_calls) }
            if ($chunk.done) { $final=$chunk }
        }
        $watch.Stop()
        if (!$final) { throw 'Truncated stream: no final metrics.' }
        $jsonValid=$null; $instruction=$null; $toolValid=$null
        if ($Case.ContainsKey('format')) {
            try {
                $parsed=$content | ConvertFrom-Json -ErrorAction Stop; $jsonValid=$true
                $instruction=($parsed.PSObject.Properties.Name -contains $Case.key)
                if ($Case.ContainsKey('expected')) { $instruction=($parsed.($Case.key) -eq $Case.expected) }
                if ($Case.id -eq 'tareas') { $instruction=(@($parsed.tareas).Count -eq 2 -and @($parsed.tareas.responsable) -contains 'Ana' -and @($parsed.tareas.responsable) -contains 'Luis') }
            } catch { $jsonValid=$false; $instruction=$false }
        } elseif ($Case.ContainsKey('expected')) { $instruction=($content.Trim() -ceq $Case.expected) }
        if ($Case.ContainsKey('tools')) { $toolValid=(@($calls | Where-Object { $_.function.name -eq 'estado_nodo' -and $_.function.arguments.nombre -eq 'laboratorio' }).Count -eq 1) }
        $tps=$null
        if ($final.eval_duration -gt 0) { $tps=$final.eval_count/($final.eval_duration/1e9) }
        [pscustomobject]@{case=$Case.id;context=$Context;loadMs=$final.load_duration/1e6;ttftMs=$ttft;firstEventMs=$firstEvent;totalMs=$watch.Elapsed.TotalMilliseconds;tokens=$final.eval_count;tokensPerSecond=$tps;jsonValid=$jsonValid;instructionPass=$instruction;toolPass=$toolValid;reviewRequired=($null -eq $instruction -and $null -eq $toolValid);error=$null}
    } catch {
        [pscustomobject]@{case=$Case.id;context=$Context;error=$_.Exception.Message}
    } finally { if ($reader) { $reader.Dispose() }; if ($response) { $response.Dispose() }; $request.Abort() }
}
$results=@(); $samples=@()
for ($r=0;$r -lt $Repetitions;$r++) {
    foreach ($case in $cases) {
        $jobs=@()
        for ($i=0;$i -lt $Concurrency;$i++) { $jobs+=Start-Job -ScriptBlock $worker -ArgumentList $c.port,$Model,$c.context,$case,$c.keepAlive }
        do {
            $memory=@(Get-Process ollama,llama-server -ErrorAction SilentlyContinue | Select-Object Id,ProcessName,WorkingSet64)
            $samples+=@{at=[DateTime]::UtcNow.ToString('o');gpu=@(Get-NexusGpu);ollamaProcesses=$memory}
            Start-Sleep -Milliseconds 300
        } while (@($jobs | Where-Object State -eq 'Running').Count)
        foreach ($job in $jobs) {
            if ($job.State -eq 'Failed') { $results+=[pscustomobject]@{case=$case.id;error=$job.ChildJobs[0].JobStateInfo.Reason.Message} }
            else { $results+=Receive-Job $job }
            Remove-Job $job
        }
    }
}
$run=[ordered]@{schemaVersion='1.0';telemetryVersion=2;at=[DateTime]::UtcNow.ToString('o');model=$Model;digest=$modelInfo[0].digest;engine=(Invoke-NexusApi '/api/version').version;context=$c.context;concurrency=$Concurrency;repetitions=$Repetitions;results=$results;samples=$samples;loadedAfter=(Invoke-NexusApi '/api/ps').models;notes=@('GPU telemetry is device-wide; RAM includes existing Ollama and llama-server processes. Samples are not strict peaks.','First load is not guaranteed cold. TTFT excludes thinking; null for tool-only responses.','Semantic quality of unscored cases requires human review. Prompts and outputs are not logged.')}
$stamp=Get-Date -Format 'yyyyMMdd-HHmmss'
$out="$PSScriptRoot/../.nexus/benchmarks/$stamp"
Write-NexusJson $run "$out.json"
$lines=@('# Benchmark real',"Model: $Model; context: $($c.context); concurrency: $Concurrency",'', '| Case | Load ms | TTFT ms | Tokens/s | Total ms | JSON | Instruction | Tool | Error |','|---|---:|---:|---:|---:|---|---|---|---|')
foreach ($row in $results) {
    if ($row.error) { $lines+="| $($row.case) | | | | | | | | $($row.error) |" }
    else { $lines+="| $($row.case) | $([Math]::Round($row.loadMs,2)) | $($row.ttftMs) | $([Math]::Round($row.tokensPerSecond,2)) | $([Math]::Round($row.totalMs,2)) | $($row.jsonValid) | $($row.instructionPass) | $($row.toolPass) | |" }
}
$lines+=@('', 'Measurements include streamed requests; device memory and process memory samples are in the private JSON. Semantic checks pending where reviewRequired=true.')
$lines | Set-Content -LiteralPath "$out.md" -Encoding UTF8
Write-Output "$out.json"
Write-Output "$out.md"
if (@($results | Where-Object error).Count) { throw 'Some benchmark requests failed; inspect recorded results.' }
