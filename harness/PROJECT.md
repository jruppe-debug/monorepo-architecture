# Global Harness

This repository is the in-place monorepo root: the existing HashLips art engine remains the application,
while `harness/` contains control-plane documentation and `packages/harness-core/` contains reusable
cross-device tooling. The eventual target repository should have this root as the GitHub control plane,
with independent project repositories referenced rather than copied wholesale.

## Source of truth

- GitHub and Markdown are canonical for instructions, project state, handoffs, and configuration intent.
- Native agent configuration is generated and reviewed rather than copied blindly.
- Secrets remain in the OS/keychain or environment and are never tracked.
- Git is the checkpoint; chat history is not recoverable project state.

## Device model

- Desktop: GPU execution and Ollama host.
- Laptop: lightweight editing, VS Code Remote SSH, and local fallback workflows.
- GitHub: source, review, issue, and release control plane.
- Optional private overlay network (for example Tailscale): transports SSH and local Ollama only.

