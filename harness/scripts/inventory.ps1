$ErrorActionPreference = "Continue"

$tools = "node","npm","git","gh","claude","opencode","copilot","ollama","code"
foreach ($tool in $tools) {
    $command = Get-Command $tool -ErrorAction SilentlyContinue
    if ($command) { "{0}: {1}" -f $tool, $command.Source } else { "{0}: NOT FOUND" -f $tool }
}

Get-CimInstance Win32_VideoController |
    Select-Object Name,AdapterRAM,DriverVersion |
    Format-Table -AutoSize
