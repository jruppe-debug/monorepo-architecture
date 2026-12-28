# Harness status

- Completed: repository scan, tool inventory, GPU inventory, existing build smoke test.
- In progress: control-plane foundation and cross-device routing scripts.
- GitHub CLI: installed and authenticated for jruppe-debug.
- Local eval: passed for harness generation and tool/domain inventory.
- Ollama: installed and executable by absolute path; verified ollama 0.40.26 and llama3.1:latest is available locally.
- Windows OpenSSH: capability installed, sshd.exe present, sshd running and automatic.
- PATH caveat: Ollama and possibly other installed CLIs may not be visible to a newly opened PATH until shell/PATH refresh or explicit absolute-path configuration.
- Workflow loop: context ingestion, buildout, and Node CPU profile stages execute locally.
- Blender MCP: runbook and prerequisite smoke test added; current smoke result is blocked because Claude, uv/uvx, and addon port 9876 are unavailable.
- Profile finding: the current harness workload is too short to provide sufficient JavaScript optimization samples.
- Missing on PATH/executable inventory: Claude, OpenCode, Copilot, Ollama, Tailscale, uv, Docker.
- ERAP1-abstract was not found at either expected local path and was not claimed as scanned.
- Blocked: GitHub repository creation is temporarily blocked by a GitHub secondary rate limit.
- Desktop: NVIDIA GeForce RTX 2060 detected.
- Agent CLIs: Claude, OpenCode, GitHub Copilot, Ollama were not detected.
- Markdown attachment mismatch: `8e885cdf-87a4-490e-b622-f84ff265294b (1).md` contains unrelated prior-session content, not the harness PDF/matrix.

