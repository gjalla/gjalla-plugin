#!/usr/bin/env bash
# Exercises scripts/check-hooks.sh: the shipped tree passes, and each kind
# of drift fails. Runs against a throwaway copy of the tree.
set -euo pipefail
cd "$(dirname "$0")/.."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fresh() {
  rm -rf "$tmp/tree"
  mkdir -p "$tmp/tree/scripts"
  cp -R claude codex cursor "$tmp/tree/"
  cp scripts/check-hooks.sh "$tmp/tree/scripts/"
}

pass=0
fail=0
expect() {
  local want="$1" name="$2"
  if bash "$tmp/tree/scripts/check-hooks.sh" >/dev/null 2>&1; then got=pass; else got=fail; fi
  if [ "$got" = "$want" ]; then
    pass=$((pass + 1))
  else
    fail=$((fail + 1))
    echo "FAIL: $name (expected $want, got $got)"
  fi
}

fresh
expect pass "shipped tree passes"

# A present commit-capture row is drift: add one to each tree and expect failure.
add_row() {
  python3 - "$1" "$2" <<'PY'
import json, sys
path, agent = sys.argv[1:]
data = json.load(open(path))
row = {"matcher": "Bash", "hooks": [{"type": "command", "command":
       f"sh -c 'p=$(cat); printf %s \"$p\" | gjalla attest add --from-hook --agent {agent}'"}]}
data["hooks"].setdefault("PostToolUse", []).append(row)
json.dump(data, open(path, "w"), indent=2)
PY
}

fresh
add_row "$tmp/tree/claude/hooks/hooks.json" claude-code
expect fail "claude carrying a commit-capture row"

fresh
add_row "$tmp/tree/codex/hooks/hooks.json" codex-cli
expect fail "codex carrying a commit-capture row"

fresh
perl -pi -e 's/sh \\"\$\{CLAUDE_PLUGIN_ROOT\}\/hooks\/gjalla\.sh\\" hook turn-end/gjalla hook turn-end/' "$tmp/tree/claude/hooks/hooks.json"
expect fail "claude row calling gjalla without the wrapper"

fresh
perl -pi -e 's/hooks\/gjalla\.sh\\" rules context --phase pre_push/hooks\/gjala.sh\\" rules context --phase pre_push/' "$tmp/tree/claude/hooks/hooks.json"
expect fail "claude row with a misspelled wrapper path"

fresh
perl -pi -e 's/\[ -f \\"\$\{CLAUDE_PLUGIN_ROOT\}\/hooks\/gjalla\.sh\\" \] \|\| exit 0; (GJALLA_FROM_PLUGIN=1 sh \\"\$\{CLAUDE_PLUGIN_ROOT\}\/hooks\/gjalla\.sh\\" rules context --phase pre_commit)/$1/' "$tmp/tree/claude/hooks/hooks.json"
expect fail "claude rules-context row without the missing-wrapper guard"

fresh
perl -ni -e 'print unless /--phase pre_push/' "$tmp/tree/claude/hooks/hooks.json"
expect fail "claude rules-context row removed"

fresh
perl -pi -e 's/hook turn-end --harness claude-code/hook turn-end/' "$tmp/tree/claude/hooks/hooks.json"
expect fail "claude collector row without --harness"

fresh
rm "$tmp/tree/claude/hooks/gjalla.sh"
expect fail "claude wrapper script missing"

fresh
perl -pi -e 's/(hook session-end --harness cursor\x27")/$1, "x": "gjalla attest add --from-hook --agent cursor"/' "$tmp/tree/cursor/hooks/hooks.json"
expect fail "cursor carrying a commit-capture row"

fresh
perl -pi -e 's/gjalla hook turn-end --harness cursor/gjalla hook turn-ended --harness cursor/' "$tmp/tree/cursor/hooks/hooks.json"
expect fail "cursor collector command renamed"

fresh
perl -pi -e 's/sh -c \x27command -v gjalla >\/dev\/null 2>&1 \|\| \{ cat >\/dev\/null; exit 0; \}; exec (gjalla hook session-start --harness cursor)\x27/$1/' "$tmp/tree/cursor/hooks/hooks.json"
expect fail "cursor row calling gjalla without the missing-CLI guard"

fresh
perl -pi -e 's/exec (gjalla hook turn-end --harness codex-cli)\x27/$1; exit 0\x27/' "$tmp/tree/codex/hooks/hooks.json"
expect fail "codex row that swallows gjalla's exit status"

fresh
perl -pi -e 's/command -v gjalla >\/dev\/null 2>&1 \|\| \{ cat >\/dev\/null; exit 0; \}; (exec gjalla hook session-end --harness codex-cli)/command -v gjalla >\/dev\/null 2>&1 || { cat >\/dev\/null; exit 7; }; $1/' "$tmp/tree/codex/hooks/hooks.json"
expect fail "codex row that fails when gjalla is missing"

fresh
rm "$tmp/tree/codex/hooks/hooks.json"
expect fail "codex hooks.json missing"

echo "check-hooks-test: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
