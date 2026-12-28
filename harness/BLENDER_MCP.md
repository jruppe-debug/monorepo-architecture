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

For local GPU/Ollama use, prefer SSH port forwarding instead of exposing Ollama publicly:

```powershell
# Desktop: enable Windows OpenSSH Server (admin PowerShell)
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.0.0.1.0
Start-Service sshd
Set-Service -Name sshd -StartupType Automatic

# Laptop: create tunnel to desktop, then call Ollama on laptop
ssh -L 11434:127.0.0.1:11434 <desktop-tailnet-name>
```

Keep SSH and Ollama firewall scope constrained to the private tailnet/VPN. Tailscale's Windows GUI
and ACL policy can also provide an SSH route; test `tailscale ssh <user>@<desktop>` only if Tailscale
SSH is enabled and allowed by policy.
