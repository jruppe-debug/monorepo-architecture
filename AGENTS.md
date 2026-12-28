# AI Harness Agent Contract

- GitHub is the canonical version-controlled source of truth.
- Treat agent CLIs as interchangeable execution engines.
- Read `harness/STATUS.md`, `harness/TASKS.md`, and `harness/HANDOFF.md` before changing this repository.
- Make one small, verifiable increment at a time.
- Never commit `.env`, tokens, machine-specific absolute paths, credentials, or `.generated/` output.
- Inspect Git status first; never silently overwrite unexplained existing changes.
- Run `npm run harness:validate` after harness or routing changes.
- Run the narrowest relevant application check after application changes.
- Record exact files changed, commands run, pass/fail output, blockers, and the next micro-step in the handoff.
- Confirm destructive, force-push, migration, deployment, or secret-exposure actions before running them.
- Execute work in bounded cycles: (1) context ingestion, (2) code buildout, (3) flame-profiled optimization/debugging.
- Feed stage 3 findings into stage 1 of the next cycle; do not issue one all-encompassing prompt.
- Prefer repository and MCP tool calls as evidence; prompts may only define scope, acceptance criteria, and routing.
- Flame graphs or equivalent call profiles are evidence, not proof; verify findings with targeted tests before changing code.

## Boot sequence

1. Read `harness/PROJECT.md` and the project status files.
2. Inspect `git status --short --branch` and remotes.
3. Load only the relevant skill or documentation.
4. Check active device/worktree ownership before editing.
5. Implement, verify, and update handoff state.

## Workflow loop

1. Ingest only relevant files/data/tool results and write an evidence manifest.
2. Make one buildout increment with explicit acceptance criteria.
3. Profile or trace the narrow workload, diagnose the hottest verified path, and make an optimization increment if justified.
4. Run targeted checks and return unresolved findings to the ingestion phase.

