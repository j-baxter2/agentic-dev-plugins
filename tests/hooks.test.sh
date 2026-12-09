#!/usr/bin/env bash
# Feeds the coordinated-build no-merge guard (a PreToolUse hook) sample Bash and PowerShell tool
# inputs and checks each decision, then runs the hook form check on sample plugins.
# Runs with a temporary HOME, so it never touches the real ~/.claude/overnight-run.active.
set -uo pipefail
cd "$(dirname "$0")/.."
merge_hook="$PWD/plugins/coordinated-build/hooks/guard-merge.sh"
HOME=$(mktemp -d)
export HOME
trap 'rm -rf "$HOME"' EXIT
fails=0

# A PATH with no jq on it, for the fail-closed cases. Directories that hold jq are dropped; any
# tool the hooks need that lives only there is linked from a shadow directory. Tools are not
# linked one by one from everywhere, because on Git Bash for Windows `ln -s` copies bash.exe
# without the msys-2.0.dll beside it, and the copy can't start (exit 127).
nojq_path=""
shadow="$HOME/nojq-bin"
mkdir -p "$shadow"
IFS=: read -ra path_dirs <<<"$PATH"
for dir in "${path_dirs[@]}"; do
  [ -n "$dir" ] || continue
  if [ -e "$dir/jq" ] || [ -e "$dir/jq.exe" ]; then
    for tool in env bash cat tr grep sed; do
      if [ -e "$dir/$tool" ] && [ ! -e "$shadow/$tool" ]; then ln -s "$dir/$tool" "$shadow/$tool"; fi
    done
  else
    nojq_path="$nojq_path:$dir"
  fi
done
nojq_path="${nojq_path#:}:$shadow"
if PATH=$nojq_path command -v jq >/dev/null 2>&1; then
  echo "test setup: could not build a PATH without jq"; exit 1
fi
# Prove each tool starts, not just that it is found: a linked copy that can't load its DLLs is
# found by command -v but exits 127, which would make the fail-closed cases pass for the wrong reason.
PATH=$nojq_path bash -c true >/dev/null 2>&1 \
  || { echo "test setup: bash on the no-jq PATH does not start (a linked copy may be missing its DLLs)"; exit 1; }
for tool in env cat tr grep sed; do
  PATH=$nojq_path "$tool" --version >/dev/null 2>&1 \
    || { echo "test setup: $tool on the no-jq PATH is missing or does not start"; exit 1; }
done

# check [--no-jq] [--ps] [--env NAME=VALUE]... <hook> <expected allow|deny> <label> <command>
# Flags in any order. --ps sends the command as the PowerShell tool instead of Bash. --env sets
# an environment variable for the hook. The hook's stderr is kept in $last_err.
# A hook that exits non-zero, or prints something that isn't a decision, is a FAIL.
last_err="" last_out=""
check() {
  local path=$PATH tool=Bash
  local -a envs=()
  while [ $# -gt 0 ]; do
    case $1 in
      --no-jq) path=$nojq_path; shift ;;
      --ps) tool=PowerShell; shift ;;
      --env) envs+=("$2"); shift 2 ;;
      --*) echo "check: unknown option $1"; exit 1 ;;
      *) break ;;
    esac
  done
  local hook=$1 expected=$2 label=$3 cmd=$4 input out rc decision errfile
  [ "$tool" = Bash ] || label="$tool: $label"
  input=$(jq -n --arg t "$tool" --arg c "$cmd" '{hook_event_name: "PreToolUse", tool_name: $t, tool_input: {command: $c}}')
  errfile="$HOME/hook.err"
  out=$(printf '%s' "$input" | PATH=$path env ${envs[@]+"${envs[@]}"} "$hook" 2>"$errfile")
  rc=$?
  last_err=$(cat "$errfile")
  last_out=$out
  if [ "$rc" -ne 0 ]; then
    echo "FAIL  $(basename "$hook"): $label: hook exited $rc"; fails=$((fails + 1)); return
  fi
  decision=allow # no output and exit 0 means the hook lets the command through
  if [ -n "$out" ]; then
    decision=$(printf '%s' "$out" | jq -r '.hookSpecificOutput.permissionDecision // "invalid"' 2>/dev/null) \
      || decision=invalid
  fi
  if [ "$decision" = "$expected" ]; then
    echo "pass  $(basename "$hook"): $label ($decision)"
  else
    echo "FAIL  $(basename "$hook"): $label: expected $expected, got $decision"; fails=$((fails + 1))
  fi
}

echo "-- coordinated-build: no-merge guard"
check "$merge_hook" allow "merge is allowed with the guard off" "gh pr merge 12 --squash"
check "$merge_hook" allow "push to main is allowed with the guard off" "git push origin main"
check --ps "$merge_hook" allow "merge is allowed with the guard off" "gh pr merge 12 --squash"
mkdir -p "$HOME/.claude" && touch "$HOME/.claude/overnight-run.active"
check "$merge_hook" deny  "merge is blocked with the guard on" "gh pr merge 12 --squash"
check "$merge_hook" deny  "API merge is blocked with the guard on" "gh api -X PUT repos/o/r/pulls/12/merge"
check "$merge_hook" deny  "GraphQL mergePullRequest is blocked" \
  "gh api graphql -f query='mutation { mergePullRequest(input: {pullRequestId: \"x\"}) { clientMutationId } }'"
check "$merge_hook" deny  "GraphQL auto-merge is blocked (any case)" \
  "gh api graphql -f query='mutation { ENABLEPULLREQUESTAUTOMERGE(input: {pullRequestId: \"x\"}) { clientMutationId } }'"
check "$merge_hook" deny  "git push origin main is blocked" "git push origin main"
check "$merge_hook" deny  "git push HEAD:main is blocked" "git push origin HEAD:main"
check "$merge_hook" deny  "git push -f to master is blocked" "git push -f origin master"
check "$merge_hook" deny  "git push refs/heads/main is blocked" "git push origin feature:refs/heads/main"
check "$merge_hook" deny  "multi-line merge is blocked" "$(printf 'cd repo &&\ngh pr merge 12')"
check "$merge_hook" allow "git push to a feature branch is allowed" "git push -u origin feature/maintenance"
check "$merge_hook" allow "ls is allowed with the guard on" "ls"
check --no-jq "$merge_hook" deny "without jq the merge guard fails closed" "ls"
check "$merge_hook" deny  "git push to a quoted main is blocked" "git push origin \"main\""
# The same guard on the PowerShell tool (Windows).
check --ps "$merge_hook" deny  "gh pr merge is blocked" "gh pr merge 12 --squash"
check --ps "$merge_hook" deny  "merge after ; is blocked" "Set-Location repo; gh pr merge 12"
check --ps "$merge_hook" deny  "merge split by a backtick continuation is blocked" \
  "$(printf 'gh pr `\n  merge 12 --squash')"
check --ps "$merge_hook" deny  "gh.exe pr merge is blocked" "gh.exe pr merge 12"
check --ps "$merge_hook" deny  "merge through & and a quoted gh.exe path is blocked" \
  "& 'C:\\Program Files\\GitHub CLI\\gh.exe' pr merge 12"
check --ps "$merge_hook" deny  "REST merge with Invoke-RestMethod is blocked" \
  "Invoke-RestMethod -Method Put -Uri https://api.github.com/repos/o/r/pulls/12/merge"
check --ps "$merge_hook" deny  "git push origin main is blocked" "git push origin main"
check --ps "$merge_hook" deny  "git push to a single-quoted main is blocked" "git push origin 'main'"
check --ps "$merge_hook" deny  "git push over a backtick continuation is blocked" \
  "$(printf 'git push `\n  origin main')"
check --ps "$merge_hook" deny  "merge with a backtick escape inside a word is blocked" 'gh pr mer`ge 12'
check --ps "$merge_hook" deny  "git.exe push origin master is blocked" "git.exe push origin master"
check --ps "$merge_hook" allow "git push to a feature branch is allowed" "git push -u origin feature/maintenance"
check --ps "$merge_hook" allow "Get-ChildItem is allowed" "Get-ChildItem"
check --no-jq --ps "$merge_hook" deny "without jq the merge guard fails closed" "Get-ChildItem"
# Script blocks and argument arrays.
check --ps "$merge_hook" deny  "push to main in Invoke-Command script block is blocked" "Invoke-Command {git push origin main}"
check --ps "$merge_hook" deny  "push to main in ForEach-Object script block is blocked" \
  "1..2 | ForEach-Object {git push origin main}"
check --ps "$merge_hook" deny  "git with an argument array to main is blocked" "& git @('push','origin','main')"
check --ps "$merge_hook" deny  "Start-Process git push main is blocked" "Start-Process git -ArgumentList 'push origin main'"
check --ps "$merge_hook" deny  "Start-Process gh pr merge is blocked" "Start-Process gh -ArgumentList 'pr merge 12 --squash'"
check --ps "$merge_hook" deny  "gh with an argument array is blocked" "& gh @('pr','merge','12')"
check --ps "$merge_hook" deny  "gh with a splatted array is blocked" "\$a = 'pr','merge','12'; & gh @a"
check --ps "$merge_hook" deny  "gh through a variable path is blocked" "& \$ghPath pr merge 12"
check --ps "$merge_hook" deny  "gh through any variable is blocked" "& \$cli pr merge 12 --squash"
check --ps "$merge_hook" deny  "gh.exe full path with an argument array is blocked" \
  "& 'C:\\Program Files\\GitHub CLI\\gh.exe' 'pr' 'merge' '12'"
# REST merge with the PR number in a variable.
check "$merge_hook" deny  "API merge with a variable PR number is blocked" "gh api -X PUT repos/o/r/pulls/\$n/merge"
check --ps "$merge_hook" deny  "REST merge with a subexpression PR number is blocked" \
  "Invoke-RestMethod -Method Put -Uri \"https://api.github.com/repos/o/r/pulls/\$(\$pr.number)/merge\""
# Things that look close but are allowed.
check --ps "$merge_hook" allow "gh pr view is allowed" "gh pr view 12"
check --ps "$merge_hook" allow "gh pr list searching merged is allowed" "gh pr list --search 'is:merged'"
check --ps "$merge_hook" allow "git push to feature is allowed" "git push origin feature"
check --ps "$merge_hook" allow "git push in a script block to feature is allowed" "Invoke-Command {git push origin feature}"
check --ps "$merge_hook" allow "Start-Process gh pr view is allowed" "Start-Process gh -ArgumentList 'pr view 12'"
check --ps "$merge_hook" allow "git merge of a feature branch is allowed" "git merge feature/x"
check --ps "$merge_hook" allow "a commit message mentioning pr merge is allowed" "git commit -m 'prepare pr merge notes'"
check --ps "$merge_hook" allow "a variable then ; then a commit message is allowed" "\$x = 1; git commit -m 'pr merge notes'"
check --ps "$merge_hook" allow "gh pr create is allowed" "gh pr create --draft --title 'Docs' --body 'x'"
check "$merge_hook" allow "gh pr view is allowed" "gh pr view 12"
check "$merge_hook" allow "git push origin feature is allowed" "git push origin feature"

# Hook form check (scripts/check-hook-form.sh): fixture plugins under the temporary HOME.
form_check="$PWD/scripts/check-hook-form.sh"
# form <expected pass|fail> <label> <hooks.json body, or - for none> [plugin.json body] [SKILL.md body]
form() {
  local expected=$1 label=$2 hooks=$3 manifest=${4:-} skill=${5:-} dir got
  dir=$(mktemp -d "$HOME/plugin.XXXXXX")
  mkdir -p "$dir/.claude-plugin" "$dir/hooks" "$dir/skills/s"
  printf '%s\n' "${manifest:-{\"name\": \"p\"\}}" >"$dir/.claude-plugin/plugin.json"
  [ "$hooks" = - ] || printf '%s\n' "$hooks" >"$dir/hooks/hooks.json"
  [ -z "$skill" ] || printf '%s\n' "$skill" >"$dir/skills/s/SKILL.md"
  if bash "$form_check" "$dir" >/dev/null 2>&1; then got=pass; else got=fail; fi
  if [ "$got" = "$expected" ]; then echo "pass  check-hook-form.sh: $label ($got)"; else
    echo "FAIL  check-hook-form.sh: $label: expected $expected, got $got"; fails=$((fails + 1)); fi
}
hook_json() { printf '{"hooks": {"PreToolUse": [{"matcher": "Bash", "hooks": [{"type": "command", "command": "x.sh"%s}]}]}}' "$1"; }
good=', "shell": "bash", "onFailure": "block"'
form pass "shell bash and onFailure block passes" "$(hook_json "$good")"
form pass "a plugin with no hooks passes" - '' $'---\nname: s\n---\nhooks: in the body is fine'
form fail "no shell fails" "$(hook_json ', "onFailure": "block"')"
form fail "shell powershell fails" "$(hook_json ', "shell": "powershell", "onFailure": "block"')"
form fail "no onFailure fails" "$(hook_json ', "shell": "bash"')"
form fail "onFailure continue fails" "$(hook_json ', "shell": "bash", "onFailure": "continue"')"
form fail "exec form (args) fails" "$(hook_json "$good"', "args": ["a"]')"
form fail "invalid JSON fails" '{"hooks": '
form fail "hooks declared in plugin.json fail" - '{"name": "p", "hooks": "./more-hooks.json"}'
form fail "hooks in skill frontmatter fail" - '' $'---\nname: s\nhooks:\n  PreToolUse: []\n---\nbody'

[ "$fails" -eq 0 ] && echo "all hook tests passed" || { echo "$fails hook test(s) failed"; exit 1; }
