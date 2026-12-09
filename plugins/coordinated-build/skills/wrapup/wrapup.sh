#!/usr/bin/env bash
# wrapup.sh: survey every git repo under a parent folder, and with --apply remove the
# worktrees and helper branches that hold nothing GitHub doesn't already have.
#
#   wrapup.sh [--apply] [--own-pid PID] [ROOT]
#
# ROOT defaults to the current directory (itself if a repo, else each repo directly under it).
# Without --apply nothing changes. It never pushes, stashes, resets or deletes unpushed work.
#
# A worktree is removed only when it is clean (untracked uv.lock ignored), its HEAD is on a
# remote branch, and it isn't locked by a live process other than --own-pid (the coordinator
# session, whose finished helpers keep their lock). A worktree-agent-* branch is deleted
# only when a remote branch contains it, and a branch whose upstream is gone only when gh
# finds its merged PR. Everything else is listed for the caller to handle.
set -u

apply=0 own_pid="" root="$PWD"
while [ $# -gt 0 ]; do
  case "$1" in
    --apply) apply=1 ;;
    --own-pid) own_pid="$2"; shift ;;
    -h|--help) sed -n 2,13p "$0"; exit 0 ;;
    *) root="$1" ;;
  esac
  shift
done

repos=()
if git -C "$root" rev-parse --show-toplevel >/dev/null 2>&1; then
  repos+=("$(git -C "$root" rev-parse --show-toplevel)")
else
  for d in "$root"/*/; do [ -e "$d/.git" ] && repos+=("${d%/}"); done
fi

on_remote() { [ -n "$(git -C "$1" branch -r --contains "$2" 2>/dev/null | head -1)" ]; }

lock_blocks() { # true when the worktree is locked by a live process that isn't ours
  local f pid
  f="$(git -C "$1" rev-parse --git-dir)/locked"
  [ -f "$f" ] || return 1
  pid=$(grep -o 'pid [0-9]*' "$f" | awk '{print $2}')
  [ -z "$pid" ] && return 0                       # locked by hand: leave it
  [ "$pid" = "$own_pid" ] && return 1
  kill -0 "$pid" 2>/dev/null                      # live other process blocks; dead one doesn't
}

[ ${#repos[@]} -eq 0 ] && { echo "no git repos found under $root"; exit 0; }

for r in "${repos[@]}"; do
  name=$(basename "$r")
  git -C "$r" fetch --quiet --prune 2>/dev/null || echo "$name: fetch failed"
  [ $apply = 1 ] && git -C "$r" worktree prune

  # Main checkout
  dirty=$(git -C "$r" status --porcelain | grep -v '^?? \.claude/$' | wc -l)
  [ "$dirty" -gt 0 ] && echo "$name: main checkout has $dirty uncommitted change(s)"

  # Local branches ahead of their upstream, or with commits on no remote
  while read -r b up track; do
    case "$b" in worktree-agent-*) continue ;; esac
    if [ -z "$up" ]; then
      on_remote "$r" "$b" || echo "$name: branch $b has commits on no remote (no upstream)"
    elif [[ "$track" == *ahead* ]]; then
      echo "$name: branch $b is $track against $up"
    elif [[ "$track" == *gone* ]]; then
      # Squash merges leave no common commit, so ask GitHub for a merged PR from this
      # branch whose head contains this branch's tip (so no later commit is lost).
      merged=""
      for n in $(cd "$r" && gh pr list --head "${up#*/}" --state merged --json number --jq '.[].number' 2>/dev/null); do
        if git -C "$r" fetch --quiet origin "pull/$n/head" 2>/dev/null &&
           git -C "$r" merge-base --is-ancestor "$b" FETCH_HEAD; then merged=$n; break; fi
      done
      if [ -z "$merged" ]; then
        echo "$name: KEEP branch $b: upstream $up is gone and no merged PR contains its tip"
      elif [ "$b" = "$(git -C "$r" branch --show-current)" ] || git -C "$r" worktree list --porcelain | grep -qx "branch refs/heads/$b"; then
        echo "$name: KEEP branch $b: PR #$merged merged, but the branch is checked out"
      elif [ $apply = 1 ]; then
        git -C "$r" branch -D "$b" >/dev/null && echo "$name: deleted branch $b (PR #$merged merged)"
      else
        echo "$name: can delete branch $b (PR #$merged merged)"
      fi
    fi
  done < <(git -C "$r" for-each-ref --format='%(refname:short) %(upstream:short) %(upstream:track)' refs/heads)

  # Worktrees (skip the main one)
  git -C "$r" worktree list --porcelain | awk '/^worktree /{print substr($0,10)}' | tail -n +2 |
  while read -r w; do
    [ -d "$w" ] || { echo "$name: worktree $w is missing (prune removes it)"; continue; }
    wdirty=$(git -C "$w" status --porcelain | grep -vE '^\?\? uv\.lock$' | wc -l)
    # Ignored files can exist only here (.env, local data): count all but rebuildable ones.
    wignored=$(git -C "$w" status --porcelain --ignored | grep '^!! ' |
      grep -vE '(^|/)(\.venv|__pycache__|node_modules|\.pytest_cache|\.ruff_cache|\.mypy_cache|\.hypothesis|[^/]*\.egg-info|dist|build)/?$|(^|/)uv\.lock$|\.pyc$' | wc -l)
    br=$(git -C "$w" branch --show-current); br=${br:-detached}
    if lock_blocks "$w"; then
      echo "$name: KEEP $w ($br): locked by another live process"
    elif [ "$wdirty" -gt 0 ]; then
      echo "$name: KEEP $w ($br): $wdirty uncommitted change(s)"
    elif [ "$wignored" -gt 0 ]; then
      echo "$name: KEEP $w ($br): $wignored ignored file(s) that may exist only here"
    elif ! on_remote "$w" HEAD; then
      echo "$name: KEEP $w ($br): commits on no remote"
    elif [ $apply = 1 ]; then
      git -C "$r" worktree unlock "$w" 2>/dev/null || true
      git -C "$r" worktree remove --force "$w" && echo "$name: removed $w ($br)"
    else
      echo "$name: can remove $w ($br)"
    fi
  done

  # Harness helper branches
  for b in $(git -C "$r" for-each-ref --format='%(refname:short)' 'refs/heads/worktree-agent-*'); do
    git -C "$r" worktree list --porcelain | grep -qx "branch refs/heads/$b" && continue
    if on_remote "$r" "$b"; then
      if [ $apply = 1 ]; then git -C "$r" branch -D "$b" >/dev/null && echo "$name: deleted branch $b"
      else echo "$name: can delete branch $b"; fi
    else
      echo "$name: KEEP branch $b: commits on no remote"
    fi
  done
done
