#!/bin/bash
# Merges Antigravity CLI overrides (settings.overrides.json) into ~/.gemini/antigravity-cli/settings.json.
# Idempotent: preserves existing settings and backs up the file first.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SETTINGS="$HOME/.gemini/antigravity-cli/settings.json"
OVERRIDES="$DIR/settings.overrides.json"

command -v jq >/dev/null 2>&1 || { echo "jq is required" >&2; exit 1; }

mkdir -p "$(dirname "$SETTINGS")"
[[ -f "$SETTINGS" ]] || echo '{}' >"$SETTINGS"

cp "$SETTINGS" "$SETTINGS.bak.$(date +%s)"

jq -s '.[0] * .[1]' "$SETTINGS" "$OVERRIDES" >"$SETTINGS.tmp" && mv "$SETTINGS.tmp" "$SETTINGS"

echo "Antigravity CLI settings merged into $SETTINGS"
