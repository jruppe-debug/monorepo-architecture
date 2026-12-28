param(
    [Parameter(Mandatory=$true)]
    [ValidateSet("desktop","laptop")]
    [string]$Target,

    [Parameter(Mandatory=$true)]
    [string]$Command,

    [string]$Config = (Join-Path $PSScriptRoot "..\config\devices.example.json")
)

$ErrorActionPreference = "Stop"
$configPath = (Resolve-Path $Config).Path
$devices = Get-Content -Raw $configPath | ConvertFrom-Json
$targetConfig = $devices.$Target

if (-not $targetConfig.sshHost) {
    throw "No sshHost configured for $Target"
}

$repoPath = $targetConfig.repoPath.Replace("/", "\")
& ssh $targetConfig.sshHost "cd /d `"$repoPath`" 2>NUL || cd `"$repoPath`"; $Command"
if ($LASTEXITCODE -ne 0) {
    throw "Remote command failed with exit code $LASTEXITCODE"
}
