Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$script:Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$script:Data = Join-Path $script:Root '.nexus'

function Read-NexusJson([string]$Path) {
    Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
}
function Write-NexusJson($Value, [string]$Path) {
    $parent = Split-Path $Path -Parent
    if (!(Test-Path $parent)) { New-Item -ItemType Directory $parent -Force | Out-Null }
    $temp = "$Path.tmp"
    $Value | ConvertTo-Json -Depth 30 | Set-Content -LiteralPath $temp -Encoding UTF8
    Move-Item -LiteralPath $temp -Destination $Path -Force
}
function Get-NexusConfig {
    $c = Read-NexusJson (Join-Path $script:Data 'config.json')
    if ($c.engine -ne 'ollama' -or $c.port -lt 1024 -or $c.port -gt 65535) { throw 'Invalid engine or port.' }
    if ($c.context -lt 512 -or $c.context -gt 32768 -or $c.parallel -lt 1 -or $c.parallel -gt 4) { throw 'Invalid resource limits.' }
    if ($c.keepAlive -notmatch '^\d{1,3}[sm]$') { throw 'Invalid keepAlive.' }
    $c
}
function Get-NexusGpu {
    $smi = Get-Command nvidia-smi -ErrorAction SilentlyContinue
    if (!$smi) { return @() }
    $raw = & $smi.Source --query-gpu=index,name,memory.total,memory.free,driver_version,temperature.gpu,utilization.gpu --format=csv,noheader,nounits 2>$null
    if ($LASTEXITCODE -ne 0) { return @() }
    @($raw | ForEach-Object {
        $v = $_ -split ',\s*'
        [pscustomobject]@{ index=[int]$v[0]; name=$v[1]; vramMiB=[int]$v[2]; freeMiB=[int]$v[3]; driver=$v[4]; temperature=$v[5]; utilization=$v[6] }
    })
}
function Find-NexusOllama {
    $local = Join-Path $script:Data 'engine/ollama.exe'
    if (Test-Path $local) { return $local }
    $cmd = Get-Command ollama -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $installed = Join-Path $env:LOCALAPPDATA 'Programs/Ollama/ollama.exe'
    if (Test-Path $installed) { return $installed }
    return $null
}
function Get-NexusHardware {
    $warnings = @()
    $os = $null; $cpu = @(); $video = @(); $disks = @()
    try {
        $os = Get-CimInstance Win32_OperatingSystem | Select-Object Caption,Version,OSArchitecture,TotalVisibleMemorySize,FreePhysicalMemory
        $cpu = @(Get-CimInstance Win32_Processor | Select-Object Name,NumberOfCores,NumberOfLogicalProcessors)
        $video = @(Get-CimInstance Win32_VideoController | Select-Object Name,AdapterCompatibility,DriverVersion)
        $disks = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Select-Object DeviceID,Size,FreeSpace)
    } catch { $warnings += 'CIM unavailable: run in a normal user PowerShell session; do not assume RAM capacity.' }
    $tailscale = Get-Command tailscale -ErrorAction SilentlyContinue
    [pscustomobject]@{
        capturedAt=[DateTime]::UtcNow.ToString('o'); os=$os; cpu=$cpu; video=$video
        gpu=@(Get-NexusGpu); disks=$disks; ollama=Find-NexusOllama
        tailscale=($null -ne $tailscale); networkAvailable=[Net.NetworkInformation.NetworkInterface]::GetIsNetworkAvailable()
        warnings=$warnings
    }
}
function Get-NexusProfile([string]$Name='auto', $Hardware) {
    if ($Name -eq 'auto') {
        if (!$Hardware.os) { throw 'Automatic profile requires successful CIM inventory.' }
        $ram = $Hardware.os.TotalVisibleMemorySize / 1MB
        $vram = 0
        foreach ($gpu in $Hardware.gpu) {
            if ([version]$gpu.driver -ge [version]'551.61') { $vram = [Math]::Max($vram, $gpu.vramMiB / 1024) }
        }
        $Name = 'cpu-only'
        foreach ($n in @(4,6,8,12,16,24,32)) {
            $p = Read-NexusJson (Join-Path $script:Root "profiles/gpu-$($n)gb.yaml")
            if ($vram -ge $n -and $ram -ge $p.minRamGiB) { $Name = "gpu-$($n)gb" }
        }
    }
    if ($Name -notmatch '^(cpu-only|gpu-(4|6|8|12|16|24|32)gb|custom)$') { throw 'Invalid profile name.' }
    $profile = Read-NexusJson (Join-Path $script:Root "profiles/$Name.yaml")
    if ($profile.minRamGiB -lt 1 -or $profile.diskGiB -lt 1 -or $profile.context -lt 512 -or $profile.context -gt 32768 -or $profile.parallel -lt 1 -or $profile.parallel -gt 4 -or $profile.policy -notin @('cpu','auto') -or @($profile.candidates).Count -lt 1) { throw 'Invalid hardware profile.' }
    foreach ($candidate in $profile.candidates) { Assert-NexusModel $candidate }
    $profile
}
function Invoke-NexusApi([string]$Path, $Body=$null, [string]$Method='GET', [int]$TimeoutSec=120) {
    if ($Path -notmatch '^/(api|v1)/[a-z/]+$') { throw 'Invalid API path.' }
    $c = Get-NexusConfig
    $args = @{ Uri="http://127.0.0.1:$($c.port)$Path"; Method=$Method; TimeoutSec=$TimeoutSec }
    if ($null -ne $Body) { $args.Body=[Text.Encoding]::UTF8.GetBytes(($Body | ConvertTo-Json -Depth 20 -Compress)); $args.ContentType='application/json' }
    Invoke-RestMethod @args
}
function Get-NexusOwnedProcess {
    $file = Join-Path $script:Data 'process.json'
    if (!(Test-Path $file)) { return $null }
    $record = Read-NexusJson $file
    $proc = Get-Process -Id $record.pid -ErrorAction SilentlyContinue
    if (!$proc) { return $null }
    if ($proc.Path -ne $record.path -or $proc.StartTime.ToUniversalTime().Ticks.ToString() -ne $record.startedTicks) { throw 'Process ownership mismatch; refusing to act.' }
    $proc
}
function Start-NexusNode {
    $c = Get-NexusConfig
    if (Get-NexusOwnedProcess) { return Invoke-NexusApi '/api/version' }
    $listener = New-Object Net.Sockets.TcpClient
    try { $listener.Connect('127.0.0.1',[int]$c.port); throw 'Port is occupied by an unmanaged service.' }
    catch [Net.Sockets.SocketException] { } finally { $listener.Dispose() }
    if (!(Test-Path -LiteralPath $c.executable)) { throw 'Ollama executable missing.' }
    $vars = @{
        OLLAMA_HOST="127.0.0.1:$($c.port)"; OLLAMA_MODELS=$c.modelsPath
        OLLAMA_NUM_PARALLEL="$($c.parallel)"; OLLAMA_MAX_LOADED_MODELS='1'
        OLLAMA_CONTEXT_LENGTH="$($c.context)"; OLLAMA_KEEP_ALIVE=$c.keepAlive
        OLLAMA_MAX_QUEUE='4'; OLLAMA_NO_CLOUD='1'; OLLAMA_NOPRUNE='1'; OLLAMA_DEBUG_LOG_REQUESTS='false'
    }
    if ($c.policy -eq 'cpu') { $vars.CUDA_VISIBLE_DEVICES='-1'; $vars.ROCR_VISIBLE_DEVICES='-1'; $vars.GGML_VK_VISIBLE_DEVICES='-1' }
    $saved = @{}
    try {
        foreach ($key in $vars.Keys) { $saved[$key]=[Environment]::GetEnvironmentVariable($key,'Process'); [Environment]::SetEnvironmentVariable($key,$vars[$key],'Process') }
        $proc = Start-Process -FilePath $c.executable -ArgumentList 'serve' -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $script:Data 'server.out.log') -RedirectStandardError (Join-Path $script:Data 'server.err.log')
        Write-NexusJson @{pid=$proc.Id; path=[IO.Path]::GetFullPath($c.executable); startedTicks=$proc.StartTime.ToUniversalTime().Ticks.ToString()} (Join-Path $script:Data 'process.json')
    } finally { foreach ($key in $saved.Keys) { [Environment]::SetEnvironmentVariable($key,$saved[$key],'Process') } }
    for ($i=0; $i -lt 30; $i++) {
        if ($proc.HasExited) { throw 'Ollama exited; inspect private .nexus/server.err.log.' }
        try { return Invoke-NexusApi '/api/version' -TimeoutSec 2 } catch { Start-Sleep -Milliseconds 500 }
    }
    Stop-NexusNode
    throw 'Ollama startup timed out; managed process stopped.'
}
function Stop-NexusNode {
    $proc = Get-NexusOwnedProcess
    if (!$proc) { return }
    # Current Ollama can spawn llama-server.exe in a subdirectory. Build a
    # descendant snapshot, constrained by executable directory and start time.
    $all = @(Get-CimInstance Win32_Process)
    $owned = @(); $parents = @($proc.Id)
    $engineRoot = (Split-Path $proc.Path -Parent) + [IO.Path]::DirectorySeparatorChar
    while ($parents.Count) {
        $next = @()
        foreach ($entry in $all) {
            if ($parents -contains [int]$entry.ParentProcessId -and $entry.ExecutablePath -and $entry.ExecutablePath.StartsWith($engineRoot,[StringComparison]::OrdinalIgnoreCase) -and $entry.CreationDate -ge $proc.StartTime) {
                $child = Get-Process -Id $entry.ProcessId -ErrorAction SilentlyContinue
                if ($child -and $child.Path -eq $entry.ExecutablePath -and [Math]::Abs(($child.StartTime-$entry.CreationDate).TotalSeconds) -lt 1) {
                    $owned += $child; $next += $child.Id
                }
            }
        }
        $parents = $next
    }
    # Stop server first so it cannot respawn a child while we clean up.
    $proc | Stop-Process
    foreach ($child in $owned) { if (!$child.HasExited) { $child | Stop-Process -ErrorAction SilentlyContinue } }
    Remove-Item -LiteralPath (Join-Path $script:Data 'process.json') -Force
}
function Assert-NexusModel([string]$Name) {
    if ($Name -notmatch '^[a-z0-9][a-z0-9._-]*:[a-zA-Z0-9._-]+$' -or $Name -match 'cloud') { throw 'Use an explicit local library model:tag; cloud models are disabled.' }
}
function Install-NexusNode([string]$Profile='auto',[switch]$DryRun,[switch]$SkipModels,[switch]$NonInteractive,[string]$Version='0.40.18') {
    if (![Environment]::Is64BitOperatingSystem) { throw 'Windows x64 required.' }
    $hw = Get-NexusHardware
    $p = Get-NexusProfile $Profile $hw
    $drive = New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($script:Root))
    if ($drive.AvailableFreeSpace -lt $p.diskGiB * 1GB) { throw 'Insufficient disk space for profile and installation overhead.' }
    if ($hw.os -and $hw.os.TotalVisibleMemorySize/1MB -lt $p.minRamGiB) { throw 'Insufficient RAM.' }
    if ($p.minVramGiB -gt 0 -and @($hw.gpu | Where-Object { $_.vramMiB -ge $p.minVramGiB*1024 -and [version]$_.driver -ge [version]'551.61' }).Count -eq 0) { throw 'Selected GPU profile exceeds verified hardware/driver capacity.' }
    if ($DryRun) { return [pscustomobject]@{ profile=$p.name; executable=Find-NexusOllama; model=$p.candidates[0]; statePath=$script:Data; writes=$false } }
    if (!(Test-Path $script:Data)) { New-Item -ItemType Directory $script:Data | Out-Null }
    $marker = Join-Path $script:Data 'owner.json'
    if (!(Test-Path $marker)) { Write-NexusJson @{project='nexus-compute'; nodeId=[guid]::NewGuid().ToString()} $marker }
    $exe = Find-NexusOllama
    if (!$exe) {
        if ($Version -notmatch '^\d+\.\d+\.\d+$') { throw 'Invalid release version.' }
        $release = Invoke-RestMethod "https://api.github.com/repos/ollama/ollama/releases/tags/v$Version"
        $asset = @($release.assets | Where-Object name -eq 'ollama-windows-amd64.zip')[0]
        if (!$asset.digest -or $asset.digest -notmatch '^sha256:[a-f0-9]{64}$') { throw 'Release has no trusted SHA256 digest; refusing unverified install.' }
        $archive = Join-Path $script:Data 'ollama.zip'
        Invoke-WebRequest -UseBasicParsing -Uri $asset.browser_download_url -OutFile $archive
        if ((Get-FileHash $archive -Algorithm SHA256).Hash.ToLower() -ne $asset.digest.Substring(7)) { throw 'Archive checksum mismatch.' }
        Expand-Archive -LiteralPath $archive -DestinationPath (Join-Path $script:Data 'engine') -Force
        Remove-Item -LiteralPath $archive
        $exe = Find-NexusOllama
    }
    $configPath = Join-Path $script:Data 'config.json'
    if (!(Test-Path $configPath)) {
        $modelsPath = Join-Path $script:Data 'models'
        # Existing user installation and model store are reused, never deleted by NEXUS.
        if ($exe -notlike "$script:Data*") {
            $modelsPath = [Environment]::GetEnvironmentVariable('OLLAMA_MODELS','User')
            if (!$modelsPath) { $modelsPath = Join-Path $env:USERPROFILE '.ollama/models' }
        }
        Write-NexusJson @{engine='ollama'; executable=$exe; port=11435; modelsPath=$modelsPath; profile=$p.name; model=$p.candidates[0]; context=$p.context; parallel=$p.parallel; keepAlive='60s'; policy=$p.policy; version='0.1.0'} $configPath
    }
    Write-NexusJson $hw (Join-Path $script:Data 'hardware.json')
    Start-NexusNode | Out-Null
    if (!$SkipModels) {
        $c = Get-NexusConfig
        $available = @( (Invoke-NexusApi '/api/tags').models )
        if (@($available | ForEach-Object { $_.name }) -notcontains $c.model) {
            Assert-NexusModel $c.model
            $modelDrive = New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($c.modelsPath))
            if ($modelDrive.AvailableFreeSpace -lt $p.diskGiB*1GB) { throw 'Insufficient space on configured model drive.' }
            Invoke-NexusApi '/api/pull' @{model=$c.model; stream=$false} POST 7200 | Out-Null
        }
    }
    Get-NexusStatus
}
function Get-NexusStatus {
    $c = Get-NexusConfig
    $owner = Read-NexusJson (Join-Path $script:Data 'owner.json')
    $state='offline'; $models=@(); $loaded=@(); $version=$null
    try {
        if (Get-NexusOwnedProcess) {
            $version=(Invoke-NexusApi '/api/version' -TimeoutSec 3).version
            $models=@((Invoke-NexusApi '/api/tags').models)
            $loaded=@((Invoke-NexusApi '/api/ps').models)
            $state='available'
        }
    } catch { $state='degraded' }
    $inventory=[ordered]@{
        schemaVersion='1.0'; nodeId=$owner.nodeId; name=$env:COMPUTERNAME
        softwareVersion='0.1.0'; engine=@{name='ollama'; version=$version}
        endpoint="http://127.0.0.1:$($c.port)/v1"; state=$state
        lastSeen=[DateTime]::UtcNow.ToString('o'); activeRequests=$null
        models=$models; loadedModels=$loaded; capabilities=@('chat'); hardware=Get-NexusHardware
    }
    Write-NexusJson $inventory (Join-Path $script:Data 'inventory.json')
    [pscustomobject]$inventory
}
Export-ModuleMember -Function *-Nexus*
