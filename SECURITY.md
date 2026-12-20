# Security

## Reporting a vulnerability

Email hello@gjalla.io with "Security" in the subject, or use GitHub's
"Report a vulnerability" on this repository. Please do not open a public issue.

Include the plugin version, the harness (Claude Code, Codex, Cursor), and
steps to reproduce. We reply within three business days.

## What this plugin does on your machine

- Runs the `gjalla` CLI from harness hooks. A hook never blocks or fails the
  agent: every failure exits 0.
- Sends nothing itself. The CLI sends session data to the host you signed in
  to. What is sent, and how to turn content capture down or off, is in
  [README.md](README.md#what-is-sent-to-gjalla-cloud).
- Installs the CLI only in two cases, both at session start:
  - Cloud sessions (`CLAUDE_CODE_REMOTE=true`): `uv tool install` (or
    `pip install --user`) of the version pinned in `claude/hooks/gjalla.sh`.
  - Self-hosted installs: a binary from the host in `gjalla-install.json`,
    checked against the SHA-256 in that file before it runs.
- Makes one network call of its own: a reachability probe to the gjalla host
  in cloud sessions. It sends no key or content in the status file it writes.

## Supported versions

The latest release on `main`.
