$ErrorActionPreference = "Continue"

function Find-CommandOrPath {
    param([string[]]$Names, [string[]]$Paths)
    foreach ($name in $Names) {
        $command = Get-Command $name -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($command) { return $command.Source }
    }
    foreach ($path in $Paths) {
        if ($path -and (Test-Path $path)) { return $path }
    }
    return $null
}

$blender = Find-CommandOrPath -Names @("blender") -Paths @(
    "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe",
    "C:\Program Files\Blender Foundation\Blender\blender.exe"
)
$uv = Find-CommandOrPath -Names @("uv") -Paths @("$env:USERPROFILE\.local\bin\uv.exe")
$uvx = Find-CommandOrPath -Names @("uvx") -Paths @("$env:USERPROFILE\.local\bin\uvx.exe")
$claude = Find-CommandOrPath -Names @("claude") -Paths @("$env:USERPROFILE\.local\bin\claude.exe")

$socket = Test-NetConnection -ComputerName 127.0.0.1 -Port 9876 -InformationLevel Quiet

Write-Host "Blender: $(if ($blender) { $blender } else { 'MISSING' })"
Write-Host "uv: $(if ($uv) { $uv } else { 'MISSING' })"
Write-Host "uvx: $(if ($uvx) { $uvx } else { 'MISSING' })"
Write-Host "Claude: $(if ($claude) { $claude } else { 'MISSING' })"
Write-Host "Blender addon socket 127.0.0.1:9876: $(if ($socket) { 'reachable' } else { 'not reachable' })"

$mcpConfigured = $false
if ($claude) {
    $mcpList = (& $claude mcp list 2>&1 | Out-String)
    Write-Host "Claude MCP list:"
    Write-Host $mcpList.Trim()
    $mcpConfigured = $mcpList -match "(?i)\bblender\b"
}
Write-Host "Claude Blender registration: $(if ($mcpConfigured) { 'found' } else { 'not found' })"

if (-not $blender -or -not $uv -or -not $uvx -or -not $claude -or -not $mcpConfigured -or -not $socket) {
    exit 1
}
