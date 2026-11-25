Import-Module "$PSScriptRoot/../windows/modules/Nexus.psm1" -Force
Describe 'Profile selection and input boundaries' {
    It 'selects 12 GB without adding multiple GPUs' {
        $hw=[pscustomobject]@{os=@{TotalVisibleMemorySize=48*1MB};gpu=@(@{vramMiB=12288;driver='617.42'},@{vramMiB=12288;driver='617.42'})}
        if ((Get-NexusProfile auto $hw).name -ne 'gpu-12gb') { throw 'Wrong profile or GPUs summed.' }
    }
    It 'falls back to CPU without NVIDIA' {
        if ((Get-NexusProfile auto @{os=@{TotalVisibleMemorySize=16*1MB};gpu=@()}).name -ne 'cpu-only') { throw 'Wrong fallback.' }
    }
    It 'rejects automatic selection when RAM is unknown' {
        $failed=$false
        try { Get-NexusProfile auto @{os=$null;gpu=@()} } catch { $failed=$true }
        if (!$failed) { throw 'Unknown hardware accepted.' }
    }
    It 'rejects path traversal in profiles' {
        $failed=$false
        try { Get-NexusProfile '../config/defaults' @{} } catch { $failed=$true }
        if (!$failed) { throw 'Traversal accepted.' }
    }
    It 'rejects cloud, URLs and implicit tags' {
        foreach ($name in @('qwen3','https://evil/model','qwen3:cloud','../../model:tag')) {
            $failed=$false
            try { Assert-NexusModel $name } catch { $failed=$true }
            if (!$failed) { throw "Unsafe model accepted: $name" }
        }
    }
    It 'accepts a pinned local model tag' { Assert-NexusModel 'qwen3.5:9b-q4_K_M' }
    It 'uses CPU when driver is too old' {
        $hw=@{os=@{TotalVisibleMemorySize=48*1MB};gpu=@(@{vramMiB=12288;driver='540.00'})}
        if ((Get-NexusProfile auto $hw).name -ne 'cpu-only') { throw 'Unsupported driver selected.' }
    }
    It 'does not choose a profile exceeding system RAM' {
        $hw=@{os=@{TotalVisibleMemorySize=8*1MB};gpu=@(@{vramMiB=24576;driver='617.42'})}
        if ((Get-NexusProfile auto $hw).name -ne 'gpu-4gb') { throw 'RAM constraint ignored.' }
    }
}
Describe 'Ownership and safe failure' {
    InModuleScope Nexus {
        It 'rejects PID reuse before stopping anything' {
            Mock Test-Path { $true }
            Mock Read-NexusJson { @{pid=123;path='C:\example\ollama.exe';startedTicks='1'} }
            Mock Get-Process { [pscustomobject]@{Path='C:\other\ollama.exe';StartTime=[datetime]::Now} }
            $failed=$false
            try { Get-NexusOwnedProcess } catch { $failed=$true }
            if (!$failed) { throw 'PID reuse was not rejected.' }
        }
        It 'treats a stale process record as stopped' {
            Mock Test-Path { $true }
            Mock Read-NexusJson { @{pid=123;path='C:\example\ollama.exe';startedTicks='1'} }
            Mock Get-Process { $null }
            if ($null -ne (Get-NexusOwnedProcess)) { throw 'Stale record considered active.' }
        }
        It 'rejects a matching executable with a different start time' {
            Mock Test-Path { $true }
            Mock Read-NexusJson { @{pid=123;path='C:\example\ollama.exe';startedTicks='1'} }
            Mock Get-Process { [pscustomobject]@{Path='C:\example\ollama.exe';StartTime=[datetime]::Now} }
            $failed=$false
            try { Get-NexusOwnedProcess } catch { $failed=$true }
            if (!$failed) { throw 'Start-time mismatch accepted.' }
        }
        It 'rejects a missing recorded executable path' {
            Mock Test-Path { $true }
            Mock Read-NexusJson { @{pid=123;path=$null;startedTicks='1'} }
            Mock Get-Process { [pscustomobject]@{Path='C:\example\ollama.exe';StartTime=[datetime]::Now} }
            $failed=$false
            try { Get-NexusOwnedProcess } catch { $failed=$true }
            if (!$failed) { throw 'Missing path accepted.' }
        }
        It 'dry run performs no state writes' {
            Mock Read-NexusJson { param($Path) Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json }
            Mock Get-NexusHardware { @{os=@{TotalVisibleMemorySize=48*1MB};gpu=@(@{vramMiB=12288;driver='617.42'})} }
            Mock Find-NexusOllama { 'C:\example\ollama.exe' }
            Mock Write-NexusJson { throw 'Dry run wrote state.' }
            Mock Start-NexusNode { throw 'Dry run launched a process.' }
            $r=Install-NexusNode -Profile auto -DryRun
            if ($r.writes -or $r.profile -ne 'gpu-12gb') { throw 'Bad dry run.' }
        }
        It 'rejects unbounded resource settings' {
            Mock Read-NexusJson { @{engine='ollama';port=11435;context=999999;parallel=1;keepAlive='60s'} }
            $failed=$false
            try { Get-NexusConfig } catch { $failed=$true }
            if (!$failed) { throw 'Unbounded context accepted.' }
        }
    }
}
