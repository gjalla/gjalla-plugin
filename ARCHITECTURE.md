# Architecture

## Where this repo sits
```mermaid
flowchart LR
  plugin["Plugin<br/>gjalla-plugin"] --> cli["CLI / Precommit<br/>gjalla-cli"]
  cli --> web["Web / API<br/>web-service"]
  sdk["Observe SDK<br/>observe"] --> web
  web --> aas["Analysis Service<br/>agentic-analysis-service"]
  web --> pg[("Postgres")]
  aas --> pg
  infra["Infrastructure<br/>infrastructure"] -. deploys .-> web
  infra -. deploys .-> aas
  classDef here fill:#dbeafe,stroke:#2563eb,stroke-width:2px
  class plugin here
```

## Modules
| Path | Owns | Talks to |
|---|---|---|
| `claude/` | Claude Code plugin: `.claude-plugin/plugin.json` (hooks path, MCP server entry), `hooks/hooks.json`, `hooks/gjalla.sh` (runs the CLI), `hooks/gjalla-install.sh` | `gjalla` CLI |
| `codex/` | Codex plugin manifest and `hooks/hooks.json` (hooks need trusting via `/hooks`) | `gjalla` CLI |
| `cursor/` | Cursor plugin manifest and hooks; hooks currently no-op (no transcript parser) | `gjalla` CLI |
| `openclaw/` | README only; no hook surface | none |
| `.claude-plugin/`, `.cursor-plugin/` | Marketplace manifests | harness marketplaces |
| `server.json` | MCP registry entry for the `gjalla` PyPI package | MCP registry |
| `scripts/` | `check-hooks.sh` (collector commands identical across harnesses), `check-mcp-env-test.sh`, `probe-host-test.sh`, `install-cli-test.sh` and their tests | CI |
| `.github/workflows/check-hooks.yml` | Runs the scripts above on pull requests | none |

## What the plugin installs and calls
```mermaid
flowchart LR
  H[harness hook event] --> G[hooks/gjalla.sh]
  G -->|gjalla on PATH| C[gjalla CLI]
  G -.->|cloud session, session-start| I[install CLI first]
  C -->|hook session-start / turn-end / session-end| W[Web / API]
  C -->|rules context before git commit/push| R[rules injected into agent]
  M[plugin.json mcpServers] --> MC[gjalla mcp serve]
```
- The plugin holds no collection logic: every hook runs a `gjalla` CLI command (see the hooks table in `README.md`).
- `hooks.json` wires session start, end of turn, session end, `PreToolUse` on `Bash` for `git *` (`rules context`), and Claude-only `Notification` and `PostToolUse` rows.
- Claude Code also registers `gjalla mcp serve` with `GJALLA_FROM_PLUGIN=1`.

## Boundaries
- The plugin sends no data to the server; the CLI does, to wherever `gjalla auth login` or `GJALLA_API_URL` points. The plugin's only network call is a reachability probe in `claude/hooks/gjalla.sh` (`README.md`).
- A hook must never block or fail the agent: every failure in `hooks/gjalla.sh` exits 0 except gjalla's own exit status.
- The three collector commands must be identical in `claude/`, `codex/`, `cursor/` `hooks.json`; `scripts/check-hooks.sh` enforces it in CI.
- Every variable the MCP server needs must be listed in `claude/.claude-plugin/plugin.json` `env`; `scripts/check-mcp-env-test.sh` fails on a gap.
- Capabilities (transcripts, memory, guardrails) are team-level switches read at run time, not per-install choices (`README.md`).
- The CLI is installed separately (`pip install gjalla`), except cloud sessions and self-hosted installs, where `hooks/gjalla.sh` installs it.
