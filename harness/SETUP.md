# Setup and test procedure

Run commands from the repository root.

## Desktop baseline

1. Install Git and GitHub CLI: `winget install --id Git.Git`
2. Install Node.js 18+ or 20+; this repository currently has Node 16.13.1 and should be upgraded because the native canvas dependency and modern tooling may require a newer runtime.
3. Install Python 3.11 using `C:\Users\JWRup\AppData\Local\Programs\Python\Python311\python.exe`.
4. Install GitHub CLI if needed: `winget install --id GitHub.cli`
5. Install Ollama only if local GPU fallback is desired: `winget install Ollama.Ollama`
6. Authenticate GitHub separately: `gh auth login`.
7. Install Claude Code/OpenCode/Copilot only through their current official installers; do not assume npm package names or entitlement access.

## Repository test

```powershell
npm install
npm run harness:validate
npm run harness:inventory
npm run build
```

`npm run build` generates 100 editions and is not a unit test. It modifies `build/`; compare that output intentionally.

## Cross-device private route

1. Install Tailscale on desktop and laptop and join both to the same private tailnet.
2. Enable Windows OpenSSH Server on the GPU desktop:
   `Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.0.0.1.0`
3. Start and enable it:
   `Start-Service sshd`
   `Set-Service -Name sshd -StartupType Automatic`
4. Copy the laptop public key and authorize it. Prefer key-only access and a firewall rule limited to the tailnet.
5. Copy `harness/config/devices.example.json` to `harness/config/devices.json` and replace placeholders. The real file is gitignored.
6. Add SSH aliases to `~/.ssh/config`:

```text
Host ai-desktop
    HostName <desktop-tailscale-ip-or-name>
    User <windows-user>
    IdentitiesOnly yes

Host ai-laptop
    HostName <laptop-tailscale-ip-or-name>
    User <windows-user>
    IdentitiesOnly yes
```

7. Test:

```powershell
ssh ai-desktop hostname
powershell -NoProfile -ExecutionPolicy Bypass -File .\harness\scripts\remote-router.ps1 -Target desktop -Command "npm run harness:validate"
```

The laptop should edit in its own clone/worktree and use Remote SSH for desktop GPU work. Do not have both machines edit the same checkout and branch simultaneously.

## Desktop GPU/Ollama

Bind Ollama to a private interface only after firewall review:

```powershell
$env:OLLAMA_HOST="0.0.0.0:11434"
ollama serve
```

Prefer access through Tailscale/SSH and firewall rules; do not publish Ollama directly to the public internet.
The desktop's RTX 2060 has 4 GB VRAM, so model selection must be based on quantization and measured fits.

