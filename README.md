# gjalla plugin

Architecture: see [ARCHITECTURE.md](ARCHITECTURE.md).

Observability and agent capabilities for agentic engineering, in one
install: session/commit telemetry, memory (rules, skills, the gjalla MCP
server) and guardrails (commit gate context, enforcement) all ship in this
plugin, harness by harness, with no per-repo setup and nothing to run by
hand.

Each capability is a team-level switch in Team Settings (transcripts,
memory, guardrails) — not a per-repo or per-install choice. The plugin
itself never changes: what it does is decided by your team's policy, read
each time it runs. Turning memory off stops the instruction block and MCP
server; turning guardrails off stops the commit-gate context and
enforcement; both default on.

Skills still also come from `npx skills add gjalla/engineering` for
harnesses without a plugin surface.

## What it collects

A trimmed transcript, as ordered events: user and assistant text, tool
names and inputs, tool result sizes and error classes, commits, with the
attestation the agent writes for them (task type, summary), context
compactions, interrupts, and subagent boundaries.

## The hooks

Every supported harness wires the same three collection points to the
`gjalla` CLI (the collector). Claude Code and Codex also wire
the guardrail rows (`gjalla rules context`) and the gjalla
MCP server:

| Event | Command | Notes |
|---|---|---|
| Session start | `gjalla hook session-start` | drains the outbox, sweeps missed deltas, refreshes this repo's rules first (inline, up to 1.5s; skills in the background), and (memory on) injects the shared instruction block |
| End of each turn | `gjalla hook turn-end` | posts the turn's delta; async where the harness supports it |
| Session end | `gjalla hook session-end` | posts the final delta, `status: ended`, with the session's context makeup |
| Before `git commit`/`git push` (Claude Code, Codex) | `gjalla rules context --phase pre_commit\|pre_push` | guardrails on: injects the rules that apply; off: silent |
| Before every Bash command (Claude Code, Codex) | `gjalla rules context` (enforcement) | guardrails on: ask/deny for an enforced rule match; off: silent |
| Human needed (Claude Code) | `gjalla attention record --from-hook --agent claude-code` | `Notification`; records an attention event for the desktop app |
| After plan approval (Claude Code) | `gjalla ledger mark spec-approved --from-hook --agent claude-code` | `PostToolUse` on `ExitPlanMode`; records the spec-approved milestone |

Commits are not a hook: the CLI reads them from the Claude Code and Codex
session transcripts (including `git commit -q`).

Claude Code also registers the gjalla MCP server
(`gjalla mcp serve`, with `GJALLA_FROM_PLUGIN=1`) for context, memory and rules tools --
empty (no tools registered) when memory is off, or when the repo already
has its own `gjalla` entry in `.mcp.json`. Codex's plugin does not
register it yet -- see `codex/README.md`.

The hooks post to wherever `gjalla auth login` configured
(`GJALLA_API_KEY`/`GJALLA_API_URL`, or the CLI's own config). The only
default host in this repo is `https://gjalla.io` in `claude/hooks/gjalla.sh`,
used solely by the cloud-session `plugin-status.json` probe when no host is
configured.

A fleet install sets everything in Claude Code managed settings (`env`): one
team key (`GJALLA_API_KEY`), `GJALLA_API_URL`, `GJALLA_TEAM`, and optionally
`GJALLA_PROJECT_ID`. Nothing is needed in the repo: `.gjalla/` is gitignored,
so a fresh clone or cloud session has no mapping, and the CLI then uses these
(a repo's own mapping still wins). People need no gjalla account. The MCP
server is handed these explicitly (`claude/.claude-plugin/plugin.json`);
`scripts/check-mcp-env-test.sh` keeps that list complete.

## Install per harness

| Harness | Directory | Status |
|---|---|---|
| Claude Code | [`claude/`](claude/) | plugin manifest + hooks + README |
| Codex CLI | [`codex/`](codex/) | plugin manifest + hooks + README — hooks need trusting via `/hooks`, see its README |
| Cursor | [`cursor/`](cursor/) | plugin manifest + hooks + README, but not yet listed in the marketplace — no Cursor transcript parser exists yet, hooks currently no-op, see its README |
| OpenClaw | [`openclaw/`](openclaw/) | README only — no hook surface to attach to, see its README |
| Devin | — | no local surface; a server-side pull through Devin's enterprise sessions API is planned, not built |

```
pip install gjalla
gjalla auth login
```

Then install the plugin for your harness (Claude Code: `claude plugin add
gjalla`; Codex: install then trust via `/hooks`, see `codex/README.md`).
Cursor isn't published to the marketplace yet — see `cursor/README.md`.

## Keeping harnesses in sync

The three collector commands are identical in `claude/`, `codex/` and `cursor/`
`hooks/hooks.json`; event names and the schema wrapper differ per harness.
`scripts/check-hooks.sh` enforces this, and CI runs `scripts/check-hooks-test.sh`
on every pull request.

## License

MIT
