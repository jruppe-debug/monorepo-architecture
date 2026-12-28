param(
    [string]$OutputDir = (Join-Path $PSScriptRoot "..\results")
)

$ErrorActionPreference = "Continue"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$outputPath = [IO.Path]::GetFullPath($OutputDir)
New-Item -ItemType Directory -Path $outputPath -Force | Out-Null

$components = [ordered]@{}
$toolNames = @(
    "git","node","npm","python","py","conda","R","Rscript","code","gh","claude",
    "opencode","copilot","ollama","ssh","tailscale","uv","docker"
)

foreach ($tool in $toolNames) {
    $command = Get-Command $tool -ErrorAction SilentlyContinue | Select-Object -First 1
    $standardPath = switch ($tool) {
        "gh" { "C:\Program Files\GitHub CLI\gh.exe" }
        "python" { "C:\Users\JWRup\AppData\Local\Programs\Python\Python311\python.exe" }
        "ollama" { "C:\Users\JWRup\AppData\Local\Programs\Ollama\ollama.exe" }
        default { $null }
    }
    if ($standardPath -and (Test-Path $standardPath)) {
        $command = [pscustomobject]@{ Source = $standardPath }
    }
    $components[$tool] = [ordered]@{
        present = [bool]$command
        path = if ($command) { $command.Source } else { $null }
        role = switch ($tool) {
            "git" { "Canonical local/remote source control" }
            "node" { "JavaScript runtime for harness and package tooling" }
            "npm" { "Node package and workspace runner" }
            "python" { "General scientific and automation runtime" }
            "py" { "Windows Python launcher" }
            "conda" { "Environment/package manager" }
            "R" { "Statistical analysis runtime" }
            "Rscript" { "Non-interactive R execution" }
            "code" { "VS Code editor/remote development" }
            "gh" { "GitHub CLI authentication and repository operations" }
            "claude" { "Default coding-agent CLI" }
            "opencode" { "Primary/fallback multi-provider coding-agent CLI" }
            "copilot" { "Fallback coding-agent CLI" }
            "ollama" { "Local model runtime for GPU/offline fallback" }
            "ssh" { "Cross-device secure shell transport" }
            "tailscale" { "Private cross-device network transport" }
            "uv" { "Fast Python tool/environment runner" }
            "docker" { "Optional isolated execution/runtime" }
        }
    }
}

$gpu = Get-CimInstance Win32_VideoController |
    Select-Object Name, AdapterRAM, DriverVersion

$standardGhPath = "C:\Program Files\GitHub CLI\gh.exe"
$ghCommand = Get-Command gh -ErrorAction SilentlyContinue | Select-Object -First 1
$ghExecutable = if ($ghCommand) { $ghCommand.Source } elseif (Test-Path $standardGhPath) { $standardGhPath } else { $null }
$gitHubAuth = [ordered]@{
    present = [bool]$ghExecutable
    authenticated = $false
    account = $null
    detail = $null
}
if ($gitHubAuth.present) {
    $authOutput = (& $ghExecutable auth status 2>&1 | Out-String).Trim()
    $gitHubAuth.detail = ($authOutput -split "`r?`n" | Select-Object -First 8) -join "`n"
    $gitHubAuth.authenticated = $authOutput -match "Logged in"
    if ($authOutput -match "account\s+([^\s]+)") { $gitHubAuth.account = $Matches[1] }
}

$searchRoots = @(
    "C:\Users\JWRup\Desktop",
    "C:\Users\JWRup\boxing-tracker",
    "C:\Users\JWRup\monorepo-architecture"
) | Where-Object { Test-Path $_ }

$extensions = @("*.db","*.sqlite","*.sqlite3","*.csv","*.tsv","*.xlsx","*.json","*.py","*.R","*.ipynb","*.md")
$domainAssets = [ordered]@{}
foreach ($searchRoot in $searchRoots) {
    $counts = [ordered]@{}
    foreach ($extension in $extensions) {
        $counts[$extension] = (@(Get-ChildItem $searchRoot -File -Recurse -Filter $extension -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -notmatch '\\(node_modules|\\.git|build|dist)\\' })).Count
    }
    $domainAssets[$searchRoot] = [ordered]@{
        present = $true
        counts = $counts
    }
}

$expectedResearchRoots = @(
    "C:\Users\JWRup\ERAP1-abstract",
    "C:\Users\jwrup\ERAP1-abstract"
)
$researchPresence = [ordered]@{}
foreach ($path in $expectedResearchRoots) {
    $researchPresence[$path] = Test-Path $path
}

$repoStatus = (& git -C $root status --porcelain 2>&1 | Out-String).Trim()
$currentBranch = (& git -C $root branch --show-current 2>&1 | Out-String).Trim()
$remote = (& git -C $root remote -v 2>&1 | Out-String).Trim()

$result = [ordered]@{
    schemaVersion = 1
    timestampUtc = (Get-Date).ToUniversalTime().ToString("o")
    repositoryRoot = $root
    git = [ordered]@{
        branch = $currentBranch
        statusPorcelain = $repoStatus
        remote = $remote
    }
    github = $gitHubAuth
    gpu = @($gpu)
    components = $components
    domainAssets = $domainAssets
    researchRoots = $researchPresence
}

$jsonPath = Join-Path $outputPath "local-eval.json"
$result | ConvertTo-Json -Depth 8 | Set-Content -Encoding UTF8 $jsonPath

$lines = @(
    "# Local harness evaluation",
    "",
    "Generated: $($result.timestampUtc)",
    "",
    "Repository: $root",
    "Branch: $currentBranch",
    "",
    "## Executable inventory",
    ""
)
foreach ($name in $components.Keys) {
    $component = $components[$name]
    $state = if ($component.present) { "present" } else { "missing" }
    $location = if ($component.path) { " - $($component.path)" } else { "" }
    $lines += "- **$name**: $state$location - $($component.role)"
}
$lines += "", "## GitHub", "", "- Present: $($gitHubAuth.present)", "- Authenticated: $($gitHubAuth.authenticated)"
if ($gitHubAuth.account) { $lines += "- Account: $($gitHubAuth.account)" }
$lines += "", "## GPU", ""
foreach ($adapter in $gpu) {
    $lines += "- $($adapter.Name) - VRAM bytes: $($adapter.AdapterRAM) - driver: $($adapter.DriverVersion)"
}
$lines += "", "## Domain/research scan", ""
foreach ($name in $domainAssets.Keys) {
    $counts = (($domainAssets[$name].counts.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ", ")
    $lines += "- $name - $counts"
}
foreach ($name in $researchPresence.Keys) {
    $lines += "- Research root $name`: $($researchPresence[$name])"
}
$lines += "", "## Git", "", "- Branch: $currentBranch", "- Porcelain status: $(if ($repoStatus) { $repoStatus } else { '<clean>' })", "- Remotes: $(if ($remote) { $remote } else { '<none>' })"

$markdownPath = Join-Path $outputPath "local-eval.md"
$lines | Set-Content -Encoding UTF8 $markdownPath

Write-Host "Wrote $jsonPath"
Write-Host "Wrote $markdownPath"

$missingRequired = @("git","node","npm").Where({ -not $components[$_].present })
if ($missingRequired.Count -gt 0) {
    Write-Error "Required components missing: $($missingRequired -join ', ')"
    exit 1
}
