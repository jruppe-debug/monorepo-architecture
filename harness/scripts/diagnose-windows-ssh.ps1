#Requires -RunAsAdministrator

[CmdletBinding()]
param(
    [switch]$Install
)

$ErrorActionPreference = "Stop"

$servers = Get-WindowsCapability -Online |
    Where-Object Name -Like "OpenSSH.Server*"

Write-Host "OpenSSH server capabilities:"
$servers | Format-Table Name, State -AutoSize | Out-String | Write-Host

if ($Install) {
    foreach ($server in $servers) {
        if ($server.State -ne "Installed") {
            Write-Host "Installing exact capability $($server.Name)"
            Add-WindowsCapability -Online -Name $server.Name
        } else {
            Write-Host "Capability already installed: $($server.Name)"
        }
    }
}

$sshdPath = Join-Path $env:WINDIR "System32\OpenSSH\sshd.exe"
Write-Host "sshd.exe: $(if (Test-Path $sshdPath) { $sshdPath } else { 'MISSING' })"

$service = Get-Service sshd -ErrorAction SilentlyContinue
if ($service) {
    $service | Format-Table Name, Status, StartType -AutoSize | Out-String | Write-Host
} else {
    Write-Host "sshd service: MISSING"
}

$listener = Get-NetTCPConnection -LocalPort 22 -State Listen -ErrorAction SilentlyContinue
Write-Host "Port 22 listener: $(if ($listener) { 'present' } else { 'missing' })"

$firewall = Get-NetFirewallRule -Enabled True -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName -match "OpenSSH|SSH" }
Write-Host "Enabled SSH firewall rules:"
$firewall | Select-Object DisplayName, Direction, Action |
    Format-Table -AutoSize | Out-String | Write-Host

if (-not $servers) {
    Write-Error "No OpenSSH.Server capability was reported."
    exit 2
}
if (-not (Test-Path $sshdPath)) {
    Write-Warning "Server capability did not register sshd.exe. Reboot and rerun; inspect Windows Update/component repair if still missing."
    exit 3
}
if (-not $service) {
    Write-Warning "sshd.exe exists but sshd service is missing."
    exit 4
}
