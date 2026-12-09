#!/usr/bin/env sh
# Tests scripts/check-no-private.sh on small made-up trees in a temporary folder. The private
# terms here are synthetic. Strings the check itself would catch (an email address, a private
# link) are put together at run time, so this file stays clean.
set -u
cd "$(dirname "$0")/.." || exit 1
check="$PWD/scripts/check-no-private.sh"
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
fails=0
at="@"
dot_ai=".ai"

# A clean tree, and a synthetic terms file kept outside it.
tree="$tmp/tree"
mkdir -p "$tree/plugins/demo"
printf 'MIT License\n\nCopyright (c) 2026 Acme Person\n\nPermission is granted.\n' >"$tree/LICENSE"
printf '# Demo\n\nInstall with demo%smarket.\n' "$at" >"$tree/README.md"
printf 'A skill about widgets.\n' >"$tree/plugins/demo/SKILL.md"
terms="$tmp/terms.txt"
printf '# synthetic terms\n\nacme\nwidgetco\nproject[ -]zebra\n' >"$terms"

# expect <pass|fail> <label> [NAME=VALUE]: run the check on the tree and compare its exit status.
expect() {
  want=$1 label=$2 setting=${3:-CHECK_NO_PRIVATE_TERMS=$terms}
  if env "$setting" sh "$check" "$tree" >"$tmp/out" 2>&1; then got=pass; else got=fail; fi
  if [ "$got" = "$want" ]; then
    echo "pass  check-no-private.sh: $label ($got)"
  else
    echo "FAIL  check-no-private.sh: $label: expected $want, got $got"
    sed 's/^/      /' "$tmp/out"
    fails=$((fails + 1))
  fi
}
# with <file> <text> <pass|fail> <label>: the same, with one extra file in the tree.
with() {
  mkdir -p "$(dirname "$tree/$1")"
  printf '%s\n' "$2" >"$tree/$1"
  expect "$3" "$4"
  rm -f "$tree/$1"
}

expect pass "a clean tree passes (the LICENSE copyright line is exempt)"
with plugins/demo/a.md "Ask Acme about it" fail "a private term fails"
with plugins/demo/a.md "ask ACME about it" fail "a private term in another case fails"
with plugins/demo/a.md "see Project-Zebra" fail "a pattern line is a regular expression"
with a.md "write to someone${at}example.org" fail "an email address fails"
with a.md "see https://claude${dot_ai}/public/abc" fail "a claude link fails"
with a.md "install demo${at}market, or uses: actions/checkout${at}v4" pass "plugin@marketplace and action@version are not email addresses"
with widgetco-notes/a.md "nothing private in the text" fail "a private term in a file path fails"
with NOTICE "Copyright (c) 2026 Acme Person" fail "a copyright line outside LICENSE is not exempt"
with dist/a.md "Acme build output" pass "dist/ is not searched"

printf 'MIT License\n\nCopyright (c) 2026 Somebody\n\nPermission is granted by Acme.\n' >"$tree/LICENSE"
expect fail "other LICENSE lines are checked"
printf 'MIT License\n\nCopyright (c) 2026 Acme Person\n\nPermission is granted.\n' >"$tree/LICENSE"

expect fail "a missing terms file fails closed" "CHECK_NO_PRIVATE_TERMS=$tmp/no-such-file.txt"
printf '# nothing yet\n\n' >"$tmp/empty.txt"
expect fail "a terms file with no patterns fails closed" "CHECK_NO_PRIVATE_TERMS=$tmp/empty.txt"
printf 'bad[pattern\n' >"$tmp/bad.txt"
expect fail "an invalid pattern fails closed" "CHECK_NO_PRIVATE_TERMS=$tmp/bad.txt"
expect pass "none runs the built-in patterns alone" "CHECK_NO_PRIVATE_TERMS=none"
printf 'write to someone%sexample.org\n' "$at" >"$tree/a.md"
expect fail "with none, an email address still fails" "CHECK_NO_PRIVATE_TERMS=none"
rm -f "$tree/a.md"

# The default terms file, inside the tree, is read and is not itself searched.
printf 'acme\n' >"$tree/.private-terms.txt"
if (unset CHECK_NO_PRIVATE_TERMS; sh "$check" "$tree" >"$tmp/out" 2>&1); then
  echo "pass  check-no-private.sh: the default terms file is read and not searched (pass)"
else
  echo "FAIL  check-no-private.sh: the default terms file is read and not searched"; fails=$((fails + 1))
fi
printf 'Ask Acme\n' >"$tree/a.md"
if (unset CHECK_NO_PRIVATE_TERMS; sh "$check" "$tree" >"$tmp/out" 2>&1); then
  echo "FAIL  check-no-private.sh: the default terms file is applied"; fails=$((fails + 1))
else
  echo "pass  check-no-private.sh: the default terms file is applied (fail)"
fi

if [ "$fails" -eq 0 ]; then echo "all leak check tests passed"; else echo "$fails leak check test(s) failed"; exit 1; fi
