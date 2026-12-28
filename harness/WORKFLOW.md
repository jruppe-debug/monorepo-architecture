# Context -> Build -> Optimize loop

This workflow replaces large, all-encompassing prompts with bounded tool-driven cycles.

## Stage 1: context ingestion

- Identify the smallest relevant repository, database, research, issue, and MCP scope.
- Read Git status and project handoff before source files.
- Call repository tools/MCPs to gather evidence rather than asking a model to infer it.
- Record sources, timestamps, tool name, scope, and result in an evidence manifest.
- Produce a single micro-task and measurable acceptance criteria.

Canonical evidence should remain in Git or the referenced external source. Session-only results belong
in the stage report until promoted.

## Stage 2: code buildout

- Make one surgical change.
- Use existing interfaces and tests.
- Do not optimize without a measured bottleneck.
- Run the narrowest relevant check.
- Record exact files, command, result, and rollback note.

## Stage 3: flame graph / profiling optimization

- Run a workload profile only against a reproducible, bounded input.
- Capture CPU, wall time, memory, I/O, or database query evidence appropriate to the workload.
- Translate Node CPU profiles or equivalent traces into a reviewable profile artifact.
- Identify the verified hot path and attempt only a testable optimization.
- Run the same workload/check again and compare.
- If there is no improvement or uncertainty remains, do not claim success; return a finding to stage 1.

For native/Node work, an initial implementation may use `node --prof` and `node --prof-process`.
For Python, use `cProfile`/`pyinstrument` or another installed profiler. A flame graph is ideal where
supported, but a call-profile text report is an acceptable fallback when the graph tool is unavailable.

## Loop routing

1. Ingestion result -> build task.
2. Build result -> profile task.
3. Profile finding -> either targeted optimization -> stage 3 verification, or stage 1 for missing evidence.
4. Stop after acceptance criteria are met or after a blocker is recorded.

No prompt should substitute for source inspection, MCP/repository calls, tests, or profiling evidence.
