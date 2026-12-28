# Blender MCP smoke test

This is a community integration, not a Blender Foundation product. Use a pinned/reviewed release
and inspect the addon and MCP package before enabling write/execute features.

## What it integrates

The MCP server is launched by the agent and communicates over a socket to an addon running inside
Blender. The Blender addon exposes scene operations and Blender Python execution to the MCP client.

Sources:

- Community repository: https://github.com/ahujasid/mcp-for-blender
- MCP package: https://pypi.org/project/mcp-for-blender/
- Local Blender addon socket default: `127.0.0.1:9876`

The addon socket has no authentication/encryption and may execute Python. Keep it on localhost,
use safe mode where supported, and do not expose port 9876 directly over Tailscale/public networks.

## Install

Run these only if the components are not already installed.

```powershell
# Claude Code native Windows installer
irm https://claude.ai/install.ps1 | iex

# Ollama
irm https://ollama.com/install.ps1 | iex

# Tailscale
winget install --id Tailscale.Tailscale --exact

# uv (required for the MCP package)
winget install --id astral-sh.uv --exact
```

Blender 3.0+ must be installed. This environment currently has Blender 5.3 at
`C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`.

Open a new terminal after installers change `PATH`, then verify:

```powershell
claude --version
ollama --version
tailscale status
uv --version
uvx --version
```

Claude account/authentication and Ollama model download are separate interactive steps.

## Register Blender MCP with Claude Code

```powershell
claude mcp add blender uvx mcp-for-blender
claude mcp list
claude mcp get blender
```

If Claude was launched from a GUI and cannot find `uvx`, use the absolute `uvx.exe` path or
register through the MCP client with `cmd /c uvx mcp-for-blender`, after confirming the package
is reviewed.

Install the Blender addon:

```powershell
uvx mcp-for-blender install-addon
```

Open Blender, enable **Interface: MCP for Blender** in Preferences, open the N-panel
**MCP for Blender** tab, and start the addon server.

## Read-only prerequisite smoke test

From the repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\harness\scripts\smoke-blender-mcp.ps1
```

The script checks:

- Blender executable
- uv/uvx
- Claude CLI
- Claude MCP registration
- localhost port 9876

It exits nonzero if required local executables or the addon socket are missing.

## Agent prompt smoke test

Start only one MCP instance (Claude Code or another MCP client, not both), open Blender, and run
this from Claude Code in the repository root:

```text
Use only the registered Blender MCP tools for this task. Do not use shell/Python directly.
Inspect the currently open Blender scene. Report the scene name and object names.
Then create a cube named MCP_SMOKE_CUBE at (0, 0, 1), verify it exists, and report the exact
tool calls/results. Do not save or overwrite a file unless I explicitly approve it.
```

Success evidence:

1. Claude MCP status shows `blender`.
2. The smoke script reports port 9876 reachable.
3. Blender scene visibly contains `MCP_SMOKE_CUBE`.
4. Claude's tool trace identifies Blender MCP calls and successful/failed results.
5. No shell/Python fallback was used.

If MCP registration works but the agent cannot see tools, fully quit/restart the agent client and
check for stale uv/uvx PATH.

## Tailscale and desktop/laptop routing

Install Tailscale on both devices and join the same tailnet:

```powershell
winget install --id Tailscale.Tailscale --exact
```

Open Tailscale and sign in. Verify:

```powershell
tailscale status
tailscale ip -4
```

For local GPU/Ollama use, prefer SSH port forwarding instead of exposing Ollama publicly.

Do not assume a hard-coded OpenSSH capability name: Windows capability revisions differ. Run an
elevated PowerShell and let Windows report the exact server capability:

```powershell
Get-WindowsCapability -Online |
  Where-Object Name -Like 'OpenSSH.Server*' |
  Format-Table Name,State

# Diagnostic only:
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\harness\scripts\diagnose-windows-ssh.ps1

# Install the exact detected server capability:
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\harness\scripts\diagnose-windows-ssh.ps1 -Install

# If the capability installed but the service is still absent, reboot and rerun:
Test-Path C:\Windows\System32\OpenSSH\sshd.exe
Get-Service sshd
Start-Service sshd
Set-Service sshd -StartupType Automatic
```

If `sshd.exe` never appears after an installed/rebooted server capability, repair/update Windows or
use Tailscale SSH where supported rather than repeatedly adding the wrong capability name.

Laptop verification:

```powershell
tailscale status
$desktop = "<desktop-tailscale-ip>"
Test-NetConnection $desktop -Port 22
ssh <desktop-user>@$desktop
```

If Windows OpenSSH works, tunnel Ollama from the laptop:

```powershell
ssh -L 11434:127.0.0.1:11434 <desktop-user>@<desktop-tailscale-ip>
```

Keep SSH and Ollama firewall scope constrained to the private tailnet/VPN.

### Loading laptop files into the desktop

This is separate from Blender MCP and does not require port 9876 to be routed publicly.

Recommended SSH/SFTP route after Windows OpenSSH works:

From the laptop:

```powershell
sftp <desktop-user>@<desktop-tailscale-ip>
put C:\path\to\project.zip C:/Users/<desktop-user>/LaptopIngest/project.zip
```

Or one-shot SCP:

```powershell
scp C:\path\to\project.zip <desktop-user>@<desktop-tailnet-ip>:C:/Users/<desktop-user>/LaptopIngest/
```

Create the desktop destination folder first. Blender can then open the copied `.blend` or project
from that folder. This route transfers files; it does not make a laptop GPU remotely available
unless the laptop uses Remote Desktop/SSH to execute on the desktop.

GUI SMB alternative on desktop (admin PowerShell):

```powershell
New-Item -ItemType Directory -Force C:\Users\<desktop-user>\LaptopIngest | Out-Null
New-SmbShare -Name LaptopIngest `
  -Path C:\Users\<desktop-user>\LaptopIngest `
  -FullAccess "$env:COMPUTERNAME\<desktop-user>"
```

From the laptop, in File Explorer enter `\\<desktop-tailscale-ip>\LaptopIngest` or map a drive:

```cmd
net use Z: \\<desktop-tailscale-ip>\LaptopIngest /user:<desktop-user> *
```

Scope SMB firewall 445 access to the tailnet and/or Tailscale interface rather than exposing
Windows file sharing to all networks. SMB should not be used as an internet-exposed file service.

For GPU/Blender work, preferred routes are:

1. VS Code Remote SSH: laptop editor opens a remote desktop folder and runs commands on desktop.
2. Windows Remote Desktop: laptop has the desktop GUI for interactive Blender.
3. SSH/SFTP/SMB: laptop transfers files to desktop, while Blender rendering happens on desktop.

Blender MCP is a local stdio/socket integration on the desktop. It is not automatically reachable
as an MCP just because the laptop can SSH. To control it from the laptop, run the agent from a
remote desktop/VS Code terminal on the desktop, or build an authenticated remote MCP bridge.
