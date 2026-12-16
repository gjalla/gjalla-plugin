# gjalla (OpenClaw): no hook surface yet

OpenClaw has no documented lifecycle-hook or plugin API, so there is nothing
for the three collector hooks to attach to. It is also not in the event
schema's harness enum (`claude-code | codex-cli | cursor | devin | custom`).

`gjalla scan` is the fallback for harnesses without a hook surface, but it
only discovers Claude Code and Codex transcripts
(`~/.claude/projects/*/*.jsonl`, `~/.codex/sessions/**/*.jsonl`). OpenClaw
sessions are not collected today.

This directory will get a plugin if OpenClaw adds a hook or plugin API, or
once `gjalla scan` learns OpenClaw's transcript paths.
