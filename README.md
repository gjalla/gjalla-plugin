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

If `gjalla` is not installed, every hook exits 0 with no output. Claude Code
gets this from `hooks/gjalla.sh`; Codex and Cursor from a `command -v gjalla`
check at the start of each hook command. When `gjalla` is installed, its
output and exit status pass through unchanged. Only Claude Code installs the
CLI for you, in cloud sessions and self-hosted installs.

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

## What is sent to gjalla cloud

The `gjalla` CLI sends everything below, not the plugin. With no API key
configured, the hooks send nothing. The host is the one described above. A
repo's own `.gjalla/config.yaml` cannot change where session data goes.

Cursor: the CLI does not collect anything for Cursor yet. Its hooks print
"Cursor transcripts are not supported yet; nothing was posted" and exit.

### Session start (Claude Code, Codex)

- Reads locally: the repo's cached rules, its git `origin` URL, the CLI's
  saved state for earlier sessions, and the transcripts of earlier sessions
  that changed since their last upload.
- Sends: a request for the repo's rules; when the repo's project is not yet known,
  its `origin` URL with credentials removed, to find the project; a request for the team's policy
  (`/api/ingest/v1/policy`) made with your API key; a background request
  for skills; any queued uploads; and uploads for earlier sessions that
  changed since their last upload (same content as turn end).

### Turn end (Claude Code, Codex)

- Reads locally: the session transcript from where the last upload stopped.
  For each commit the agent made: `git show --stat`, the `origin` URL and the
  branch.
- Keeps a local copy of the transcript in `~/.gjalla/transcripts/` (up to 2 GB
  across all sessions). The copy is not uploaded as a file.
- Sends, to `<host>/api/ingest/v1/sessions`:
  - the text of each user and assistant message, capped at 32 KiB each, and
    for assistant messages the model and token counts;
  - each tool call: its name and input, capped at 8 KiB;
  - each tool result: its size, whether it failed, the error class, and for a
    failure the first 200 characters of the error;
  - each commit: the SHA, branch, file paths (up to 200), counts of files,
    insertions and deletions, the subject (200 characters) and the repo URL;
  - compactions, interrupts, and subagent start and end (with the subagent's
    description), in Claude Code;
  - session facts: start time, models, a SHA-256 of the working
    directory path, the `origin` URL, the starting branch, and the entrypoint,
    prompt source, permission mode and app;
  - Claude Code only: the signed-in person's email and account ID, from
    Claude Code's environment variables. With `GJALLA_MANAGED=1` and no email
    variable, the email comes from Claude Code's `.claude.json`;
  - Codex only: the ChatGPT account and user IDs from the session file, and
    the email from Codex's `auth.json` if that user is still signed in. If your team's
    policy lists that account's workspace as collected another way, the CLI
    sends nothing for the session.
- Does not send: the text of tool results (other than the error excerpt above),
  assistant thinking, or the transcript file.
- A delta that cannot be sent is written to `~/.gjalla/outbox/` (up to 200 MiB)
  and retried.

Message text and tool inputs are sent only when the team's transcript content
policy is on and the host is one you chose: `gjalla.io`, `dev.gjalla.io`, a
host in your own `~/.gjalla/config.yaml`, or the host of the installed plugin.
Otherwise the CLI blanks message text, blanks every tool input value except
the name of a skill, a subagent type, a memory key and scope, and the command
and subcommand names of `gjalla` calls, and drops error excerpts. A policy
that is missing or cannot be fetched counts as off. If the policy server is
unreachable and the send fails, the outbox keeps the redacted text until the
entry is retried.

Before anything is sent or queued, secret-shaped values, card numbers and
SSNs are replaced. Emails and phone numbers are replaced too when the team
policy asks. The counts per kind are sent, never the values.

### Session end (Claude Code, Codex)

- Sends the same as turn end, plus an `ended` event.
- Claude Code only: reads `CLAUDE.md` files, skill descriptions and MCP
  settings locally, and sends a size estimate in tokens for each category
  (instructions, skills, tool schemas, system prompt), not their content.
- Then, in a background process, asks `<host>/api/observe/v1/transcripts/check`
  whether the server wants this session's tool outputs. Only if it answers yes,
  the CLI reads the transcript (or the local copy) and uploads each tool
  result's text to `<host>/api/observe/v1/transcripts`, redacted as above and
  cut to 400 characters (the first 200 and last 200), up to 20,000 results and
  8 MiB. This goes only to a host you chose, as above. A failed upload is
  retried at later session starts.

### Before `git commit`/`git push` and before every Bash command (Claude Code, Codex)

`gjalla rules context` reads the repo's cached rules and the command from the
hook payload. It uploads nothing. When an API key is configured, it asks
the policy endpoint whether guardrails are on.

### Notification and plan approval (Claude Code)

`gjalla attention record` and `gjalla ledger mark spec-approved` write to files
under the repo's `.gjalla/`. They make no network request.

### Turning content capture down or off

The CLI has no local setting for it. The team's transcript content policy
decides, and an admin changes it in Team Settings (see the top of this
file). With no API key configured, the hooks send nothing.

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
