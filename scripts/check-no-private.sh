#!/usr/bin/env sh
# Leak check: fails when the tree holds anything private. Used by pre-commit and build-zip.sh.
#
#   check-no-private.sh [ROOT]     (ROOT defaults to the repo root)
#
# Every file under ROOT is searched (not .git/ or dist/), and so is every file path, for two
# sets of patterns. Both are extended regular expressions, matched without regard to case.
#
# 1. Built in: email addresses, and links to claude.ai pages.
# 2. Private terms: the names of people, organisations, accounts and projects that must never
#    appear here. A public repo can't list them, so they come from a local file, one pattern
#    per line (blank lines and lines starting with # are skipped):
#      $CHECK_NO_PRIVATE_TERMS, else .private-terms.txt in ROOT (ignored by git).
#
# Fails closed: with no terms file, or an empty one, it exits 1. To run the built-in patterns
# alone, set CHECK_NO_PRIVATE_TERMS=none.
# Exemptions: the copyright line of LICENSE, which has to name the copyright holder, and the
# public owner handle where it names this repo or a plugin author.
# Exit 0 when clean, 1 on any hit or when the check can't run.
set -u

root=${1:-$(dirname "$0")/..}
cd "$root" || { echo "check-no-private: cannot enter $root" >&2; exit 1; }

default_terms=.private-terms.txt
terms=${CHECK_NO_PRIVATE_TERMS:-$default_terms}

patterns=$(mktemp) || exit 1
hits=$(mktemp) || exit 1
trap 'rm -f "$patterns" "$hits"' EXIT

# Built-in patterns.
cat >"$patterns" <<'EOF'
[a-z0-9._%+-]+@[a-z0-9-]+(\.[a-z0-9-]+)*\.[a-z][a-z]+
claude\.ai/
EOF

if [ "$terms" = none ]; then
  echo "check-no-private: built-in patterns only (CHECK_NO_PRIVATE_TERMS=none)" >&2
else
  if [ ! -r "$terms" ]; then
    echo "check-no-private: no private terms file at $terms." >&2
    echo "  Write one pattern per line in $default_terms (git ignores it), name another file in" >&2
    echo "  CHECK_NO_PRIVATE_TERMS, or set CHECK_NO_PRIVATE_TERMS=none to skip the private terms." >&2
    exit 1
  fi
  before=$(wc -l <"$patterns")
  tr -d '\r' <"$terms" | grep -v '^[[:space:]]*$' | grep -v '^[[:space:]]*#' >>"$patterns"
  if [ "$(wc -l <"$patterns")" -eq "$before" ]; then
    echo "check-no-private: $terms has no patterns in it." >&2
    exit 1
  fi
  # The terms file must never be committed.
  if [ "$terms" = "$default_terms" ] && git ls-files --error-unmatch "$default_terms" >/dev/null 2>&1; then
    echo "check-no-private: $default_terms is tracked by git. Remove it with: git rm --cached $default_terms" >&2
    exit 1
  fi
fi

# A pattern that isn't a valid expression must fail the check, not pass it.
printf '' | grep -E -f "$patterns" >/dev/null 2>&1
if [ $? -gt 1 ]; then
  echo "check-no-private: a pattern is not a valid extended regular expression." >&2
  exit 1
fi

files() {
  find . -type f ! -path './.git/*' ! -path './dist/*' ! -path "./$default_terms" | LC_ALL=C sort
}

status=0

# File contents (-I skips binary files).
files | while IFS= read -r f; do
  grep -nIiE -f "$patterns" "$f" /dev/null
done | grep -vE '^\./LICENSE:[0-9]+:Copyright \(c\) [0-9]+ '   | grep -vE '^[^:]+:[0-9]+:.*(j-baxter2/agentic-dev-plugins|"name": "j-baxter2")' >"$hits"
if [ -s "$hits" ]; then
  echo "check-no-private: private content found:" >&2
  cat "$hits" >&2
  status=1
fi

# File paths.
files | grep -iE -f "$patterns" >"$hits"
if [ -s "$hits" ]; then
  echo "check-no-private: private terms in file paths:" >&2
  cat "$hits" >&2
  status=1
fi

[ $status -eq 0 ] && echo "check-no-private: clean ($(files | wc -l | tr -d ' ') files)"
exit $status
