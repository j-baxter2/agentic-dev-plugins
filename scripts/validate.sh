#!/usr/bin/env bash
# Validate the marketplace and every plugin with Claude Code's own validator
# (`claude plugin validate --strict`: warnings fail too), then checks that every plugin command
# hook uses the agreed Windows-safe form. Used by pre-commit and CI.
set -euo pipefail
cd "$(dirname "$0")/.."
if ! command -v claude >/dev/null 2>&1; then
  echo "claude CLI not found: install Claude Code to run plugin validation" >&2
  exit 1
fi
status=0
for target in . plugins/*/; do
  if out=$(claude plugin validate --strict "$target" 2>&1); then
    echo "ok   $target"
  else
    echo "FAIL $target"; echo "$out"; status=1
  fi
done

# Every plugin command hook uses the Windows-safe form (see README "Windows").
scripts/check-hook-form.sh || status=1
exit $status
