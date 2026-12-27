# gjalla (Codex and ChatGPT Work)

Observability for your coding agent sessions. The hooks all shell out to
the `gjalla` CLI; see the [hooks table in the root README](../README.md#the-hooks).

The CLI is the collector. For what it reads, uploads and does not upload at
each hook, see
[What is sent to gjalla cloud](../README.md#what-is-sent-to-gjalla-cloud).
Differences for Codex: no context makeup is sent. The ChatGPT account and
user IDs recorded in the session are sent, plus the email from Codex's
`auth.json` if that user is still signed in. No token is sent.

Each hook command first checks that `gjalla` is on `PATH` and exits 0 with no
output if it is not, so an install without the CLI never shows a hook failure.

The hooks are `SessionStart`, `Stop` (async) and `SessionEnd`, plus three
`PreToolUse` rows matching `^Bash$` that run `gjalla rules context`
(before `git commit`, before `git push`, and for every Bash command).

## MCP server

Unlike the Claude Code plugin, this manifest does not register the gjalla
MCP server (`gjalla mcp serve`) yet -- the
`agent-plugins.org` plugin schema this repo declares (`.codex-plugin/
plugin.json`'s `$schema`) doesn't document an `mcpServers` key, and
guessing one risks a manifest Codex silently ignores or rejects. Wire the
gjalla MCP server via `.mcp.json` (`gjalla setup mcp`) in the meantime, or
add it here once Codex's actual plugin-schema support is confirmed.

## Setup

```
pip install gjalla
gjalla auth login
codex plugin marketplace add gjalla/gjalla-plugin
codex plugin add gjalla@gjalla-plugin
```

The ChatGPT desktop app shares the CLI's plugins and session files, so this
also covers ChatGPT Work tasks that run on the computer. Restart the app after
installing. Work tasks run in the cloud are not collected.

## Trusting the plugin's hooks

Codex does not auto-trust plugin-bundled hooks. After installing this
plugin, run `/hooks` in the Codex CLI, find the `gjalla` entries
(they'll show as "untrusted, pending review"), and trust them. Until you
do, Codex silently skips them — including under `codex exec`, which does
not prompt (see [openai/codex#46210](https://github.com/openai/codex/issues/46210)).
If a session isn't showing up in gjalla, check `/hooks` first.

## Harness tagging

Codex sessions are tagged and parsed correctly via `--harness codex-cli`.
