#!/usr/bin/env bash
# PreToolUse guard for the Bash and PowerShell tools: the no-merge guard.
# While ~/.claude/overnight-run.active exists (the afk skill creates it, the user removes it),
# nothing may be merged or pushed to main or master: no gh pr merge, no REST or GraphQL merge
# or auto-merge, no git push to them. Without the file the hook allows everything.
# Fails closed: if the input can't be read, the command is denied.

# Fixed reasons only (no quotes or backslashes), so the JSON needs no jq.
deny() {
  printf '{"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny", "permissionDecisionReason": "%s"}}\n' "$1"
  exit 0
}
command -v jq >/dev/null 2>&1 || deny "coordinated-build: jq is not installed, so the merge guard cannot read the command. Install jq."
cmd=$(jq -er '.tool_input.command // ""') || deny "coordinated-build: could not read the shell command from the hook input."

[ -e "$HOME/.claude/overnight-run.active" ] || exit 0

# One line, lower case. PowerShell's backtick is both line continuation and an escape
# (mer`ge is merge), so check the command twice: backticks as spaces, then backticks removed.
lc=$(printf '%s' "$cmd" | tr '\n\r\t' '   ' | tr '[:upper:]' '[:lower:]')
lc=$(printf '%s\n%s' "$(printf '%s' "$lc" | tr '`' ' ')" "$(printf '%s' "$lc" | tr -d '`')")
reason="No-merge guard is on (~/.claude/overnight-run.active exists): open PRs only, never merge or push to main or master. Only the user turns it off, by removing that file."
# The program: gh or gh.exe (maybe the end of a quoted path, & 'C:\...\gh.exe'), or any
# PowerShell variable ($gh, $ghPath, ${cli}), since a variable can hold the path.
caller="(gh(\\.exe)?|[\$][{]?[a-z0-9_:]+[}]?)['\"]?"
# Then, before any ; | or &, the tokens pr and merge, separated only by spaces, quotes or commas:
# gh pr merge, Start-Process gh -ArgumentList 'pr merge 12', & gh @('pr','merge','12').
gh_merge="${caller}([[:space:]]|[[:space:]][^;|&]*[^a-z0-9_-])pr['\",[:space:]]+merge([^a-z0-9_-]|\$)"
# An argument array for a splat ($a = 'pr','merge'; & gh @a).
gh_array="['\"]pr['\"][[:space:]]*,[[:space:]]*['\"]merge['\"]"
# REST merge with any PR number, literal or not (pulls/12/merge, pulls/\$n/merge, pulls/\$(\$pr.number)/merge).
if printf '%s' "$lc" | grep -qE "${gh_merge}|${gh_array}|pulls/[^/[:space:]]+/merge|mergepullrequest|enablepullrequestautomerge"; then
  deny "$reason"
fi
# git or git.exe (or a variable) then a push token (also quoted, in an array or an -ArgumentList
# string), and main or master as a token (maybe quoted, in a script block or an array).
if printf '%s' "$lc" | grep -qE "(^|[^a-z_-])(git(\\.exe)?|[\$][{]?[a-z0-9_:]+[}]?)['\"]?[[:space:]](.*[^a-z0-9_-])?push([^a-z0-9_-]|\$)" \
   && printf '%s' "$lc" | grep -qE "[[:space:]:+,(]['\"]?(refs/heads/)?(main|master)['\"]?([[:space:];&|),}]|\$)"; then
  deny "$reason"
fi
exit 0
