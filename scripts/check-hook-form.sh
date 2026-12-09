#!/usr/bin/env bash
# Checks that every plugin command hook uses the agreed Windows-safe form (see README "Windows"):
# it runs its .sh script in bash, also on Windows (`"shell": "bash"`: Git Bash, never the
# PowerShell fallback), and a hook that can't run blocks the call (`"onFailure": "block"`).
# Hooks must live in hooks/hooks.json, so this check sees them all: hooks declared in
# plugin.json or in skill or agent frontmatter fail.
# Usage: check-hook-form.sh [plugin-dir ...] (default: every plugin under plugins/).
# Used by validate.sh; tested by tests/hooks.test.sh.
set -uo pipefail
command -v jq >/dev/null 2>&1 || { echo "jq not found: install jq to check the hook form" >&2; exit 1; }
if [ $# -eq 0 ]; then
  cd "$(dirname "$0")/.."
  set -- plugins/*/
fi
status=0
for plugin in "$@"; do
  plugin=${plugin%/}
  manifest="$plugin/.claude-plugin/plugin.json"
  if [ -f "$manifest" ]; then
    if ! has=$(jq -r 'has("hooks")' "$manifest" 2>/dev/null); then
      echo "FAIL $manifest (not valid JSON)"; status=1
    elif [ "$has" = true ]; then
      echo "FAIL $manifest: declares \"hooks\"; put hooks in hooks/hooks.json so the form check sees them"
      status=1
    fi
  fi
  # Frontmatter only: the lines between the opening --- and the next ---.
  for md in "$plugin"/skills/*/SKILL.md "$plugin"/agents/*.md; do
    [ -f "$md" ] || continue
    if awk 'NR==1 && !/^---[[:space:]]*$/ {exit 1} NR>1 && /^---[[:space:]]*$/ {exit 1} NR>1 && /^hooks:/ {found=1; exit 0} END {exit !found}' "$md"; then
      echo "FAIL $md: declares hooks in frontmatter; put hooks in hooks/hooks.json so the form check sees them"
      status=1
    fi
  done
  hooks="$plugin/hooks/hooks.json"
  [ -f "$hooks" ] || continue
  if ! bad=$(jq -r '[.hooks[][] | .hooks[] | select(.type == "command")
          | select(.shell != "bash" or .onFailure != "block" or has("args"))
          | (.command // "(no command)")] | .[]' "$hooks" 2>&1); then
    echo "FAIL $hooks (not valid JSON, or not the hooks.json shape):"; echo "$bad"; status=1; continue
  fi
  if [ -n "$bad" ]; then
    echo "FAIL $hooks: command hooks need \"shell\": \"bash\" and \"onFailure\": \"block\", and no \"args\":"
    echo "$bad"; status=1
  else
    echo "ok   $hooks (hook form)"
  fi
done
exit $status
