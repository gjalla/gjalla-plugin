# gjalla (Cursor)

Observability for your coding agent sessions. Three hooks (`sessionStart`,
`stop`, `sessionEnd`), all shelling out to the `gjalla` CLI; see the
[hooks table in the root README](../README.md#the-hooks).

The CLI is the collector. For what it reads, uploads and does not upload, see
[What is sent to gjalla cloud](../README.md#what-is-sent-to-gjalla-cloud):
for Cursor, nothing yet.

Each hook command first checks that `gjalla` is on `PATH` and exits 0 with no
output if it is not.

## Setup

```
pip install gjalla
gjalla auth login
```

## A note on `stop`

Unlike Claude Code and Codex, Cursor's hook system has no `async` flag —
`stop` runs synchronously and briefly holds up the end of your turn while
`gjalla hook turn-end` posts. A 5-second timeout caps the worst case; in
practice it's single-digit milliseconds after the first turn (the CLI
only parses what's new). `sessionStart` and `sessionEnd` are fire-and-forget
by Cursor's own design, so they never block.

## Not collecting yet

Cursor hooks call `gjalla hook --harness cursor`, which currently no-ops
with a clear message — no Cursor transcript parser exists yet. This directory isn't
listed in `.cursor-plugin/marketplace.json` yet for that reason; it ships
correct hooks.json/plugin.json ready for when the parser lands.
