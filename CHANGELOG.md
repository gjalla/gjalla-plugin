# Changelog

Versions are the Claude Code plugin's (`claude/.claude-plugin/plugin.json`).

## 0.1.3 (2026-12-20)

- Cloud sessions install a pinned CLI version (`gjalla==0.11.4`) instead of the latest. `GJALLA_CLI_SPEC` still overrides it.
- The pip fallback no longer passes `--break-system-packages`.
- Codex and Cursor hooks do nothing when the CLI is missing, instead of failing.
- README lists what each hook sends. `SECURITY.md` added.
- Listing text: "Observability, insights, optimization for your agent fleets."

## 0.1.2 (2026-12-03)

- The MCP server receives `GJALLA_TEAM_ID` and `GJALLA_PROJECT_ID`.
- Also shipped since 0.1.1 without a version change:
  - Commit-capture hook removed; commits are read from transcripts.
  - Attention and plan-approval hooks added (Claude Code).
  - Self-hosted installs: session start installs the standalone CLI binary, verified by SHA-256.
  - The MCP server receives the API URL, key, person email and managed flag.

## 0.1.1 (2026-10-22)

- Hooks run through `gjalla.sh`, so cloud sessions install the CLI at session start.

## 0.1.0 (2026-09-20)

- The plugin only collects: three hooks per harness.
