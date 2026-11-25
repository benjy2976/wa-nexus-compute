[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateSet('Enable','Disable','Status')][string]$Action='Status',
    [string]$Address,
    [string]$AllowedClient='LocalSubnet'
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
Import-Module "$PSScriptRoot/modules/Nexus.psm1" -Force
$marker="$PSScriptRoot/../.nexus/lan.json"
$registry='HKLM:\SYSTEM\CurrentControlSet\Services\PortProxy\v4tov4\tcp'
function Get-Mapping([string]$Key) {
    if (!(Test-Path $registry)) { return $null }
    $props=Get-ItemProperty -LiteralPath $registry
    $prop=$props.PSObject.Properties[$Key]
    if ($prop) { return $prop.Value }
    return $null
}
if ($Action -eq 'Status') {
    if (Test-Path $marker) { Read-NexusJson $marker; netsh interface portproxy show v4tov4 }
    else { Write-Output 'LAN forwarding is not configured by NEXUS.' }
    return
}
$principal=New-Object Security.Principal.WindowsPrincipal ([Security.Principal.WindowsIdentity]::GetCurrent())
if (!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Open PowerShell as Administrator to configure the LAN proxy and its scoped firewall rule.' }
if ($Action -eq 'Disable') {
    if (!(Test-Path $marker)) { return }
    $m=Read-NexusJson $marker
    $actual=Get-Mapping "$($m.address)/$($m.port)"
    if ($actual -and $actual -ne "127.0.0.1/$($m.port)") { throw 'Port proxy ownership changed; refusing to remove it.' }
    $rule=Get-NetFirewallRule -Name $m.rule -ErrorAction SilentlyContinue
    if ($rule -and $rule.Description -ne $m.owner) { throw 'Firewall rule ownership changed.' }
    if ($PSCmdlet.ShouldProcess($m.address,'Remove NEXUS LAN forwarding and its firewall rule')) {
        if ($actual) {
            netsh interface portproxy delete v4tov4 "listenaddress=$($m.address)" "listenport=$($m.port)" protocol=tcp
            if ($LASTEXITCODE -ne 0) { throw 'Failed to remove port proxy.' }
        }
        if ($rule) { $rule | Remove-NetFirewallRule }
        Remove-Item -LiteralPath $marker
    }
    return
}
$ip=$null
if (![Net.IPAddress]::TryParse($Address,[ref]$ip) -or $ip.AddressFamily -ne [Net.Sockets.AddressFamily]::InterNetwork -or $Address -notmatch '^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)') { throw 'Address must be a local RFC1918 LAN IPv4 address.' }
$adapter=@(Get-NetIPAddress -AddressFamily IPv4 -IPAddress $Address -ErrorAction Stop)
if ($adapter.Count -ne 1) { throw 'Select a unique local interface address.' }
if ($AllowedClient -ne 'LocalSubnet') {
    $client=$null
    if (![Net.IPAddress]::TryParse($AllowedClient,[ref]$client) -or $client.AddressFamily -ne [Net.Sockets.AddressFamily]::InterNetwork -or $AllowedClient -notmatch '^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)') { throw 'AllowedClient must be LocalSubnet or a private IPv4 address.' }
}
$c=Get-NexusConfig
Invoke-NexusApi '/api/version' -TimeoutSec 5 | Out-Null
$owner=(Read-NexusJson "$PSScriptRoot/../.nexus/owner.json").nodeId
$ruleName="NEXUS-Compute-LAN-$owner"
$description="NEXUS Compute LAN owner $owner"
$key="$Address/$($c.port)"
$existing=Get-Mapping $key
if (Test-Path $marker) {
    $m=Read-NexusJson $marker
    if ($m.address -eq $Address -and $m.port -eq $c.port -and $m.allowedClient -eq $AllowedClient -and $existing -eq "127.0.0.1/$($c.port)") {
        $ownedRule=Get-NetFirewallRule -Name $ruleName -ErrorAction Stop
        if ($ownedRule.Description -ne $description -or $ownedRule.Enabled -ne 'True') { throw 'Firewall rule is modified or disabled; inspect before proceeding.' }
        Write-Output "Already configured: http://$($Address):$($c.port)/v1"
        return
    }
    throw 'Disable the existing NEXUS LAN configuration before changing it.'
}
if ($existing -or (Get-NetFirewallRule -Name $ruleName -ErrorAction SilentlyContinue)) { throw 'Unmanaged proxy or rule exists; refusing to overwrite.' }
if ((Get-Service iphlpsvc).Status -ne 'Running') { throw 'IP Helper service must be running for Windows portproxy.' }
if (!$PSCmdlet.ShouldProcess("$Address port $($c.port)","Enable LAN access for $AllowedClient on $($adapter[0].InterfaceAlias)")) { return }
$createdRule=$false; $createdProxy=$false
try {
    New-NetFirewallRule -Name $ruleName -DisplayName 'NEXUS Compute LAN' -Description $description -Direction Inbound -Action Allow -Protocol TCP -LocalAddress $Address -LocalPort $c.port -RemoteAddress $AllowedClient -InterfaceAlias $adapter[0].InterfaceAlias -Profile Any -EdgeTraversalPolicy Block | Out-Null
    $createdRule=$true
    netsh interface portproxy add v4tov4 "listenaddress=$Address" "listenport=$($c.port)" connectaddress=127.0.0.1 "connectport=$($c.port)" protocol=tcp
    if ($LASTEXITCODE -ne 0) { throw 'Failed to configure port proxy.' }
    $createdProxy=$true
    Write-NexusJson @{address=$Address;port=$c.port;allowedClient=$AllowedClient;rule=$ruleName;owner=$description;endpoint="http://$($Address):$($c.port)/v1"} $marker
} catch {
    if ($createdProxy) { netsh interface portproxy delete v4tov4 "listenaddress=$Address" "listenport=$($c.port)" protocol=tcp }
    if ($createdRule) { Remove-NetFirewallRule -Name $ruleName }
    throw
}
Write-Output "Configured: http://$($Address):$($c.port)/v1"
Write-Output 'Verify /v1/models from the client. HTTP is unencrypted; Ollama does not authenticate LAN callers.'
