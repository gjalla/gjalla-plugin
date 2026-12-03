#!/usr/bin/env bash
# The Claude Code MCP server entry hands the CLI an explicit env list; a managed-settings variable missing from it never
# reaches `gjalla mcp serve`, so a fleet install with no repo mapping would read the wrong scope. Fails on any gap.
set -euo pipefail
manifest="$(dirname "$0")/../claude/.claude-plugin/plugin.json"
missing=0
for var in GJALLA_API_KEY GJALLA_API_URL GJALLA_TEAM GJALLA_TEAM_ID GJALLA_PROJECT_ID GJALLA_MANAGED; do
  if ! grep -q "\"$var\": \"\${$var:-}\"" "$manifest"; then
    echo "MISSING in $manifest mcpServers.gjalla.env: $var"; missing=1
  fi
done
python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$manifest"
[ "$missing" = 0 ] && echo "ok: the MCP server receives every managed-settings variable"
exit "$missing"
