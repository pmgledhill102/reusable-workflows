#!/bin/sh
#
# Runs every rule over tests/ and compares what it flags with the
# `# want: <rule>` comments there. A line flagged without one fails, and so
# does a comment whose line is not flagged. Then checks what check.sh does with
# a denial, a warning, a clean directory and a rule that does not parse.
#
# Usage: terraform-rules/test.sh

set -eu

# The tests read the plain output, which check.sh rewrites in GitHub Actions.
unset GITHUB_ACTIONS

here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
failed=0

fail() {
  echo "FAIL: $*"
  failed=1
}

# expect <exit status> <label>: runs check.sh in the current directory.
expect() {
  got=0
  "$here/check.sh" >"$tmp/out" 2>&1 || got=$?
  if [ "$got" -eq "$1" ]; then
    echo "ok: $2"
  else
    fail "$2: exit $got, expected $1"
    cat "$tmp/out"
  fi
}

cd "$here/tests"
expect 2 "a denial fails the check"
sed -nE 's/^([^:]+:[0-9]+):[0-9]+: .*\(opa_([a-z0-9_]+)\)$/\1 \2/p' "$tmp/out" | sort >"$tmp/got"
grep -rn --include='*.tf' '# want: ' . |
  sed -E 's/^\.\/([^:]+:[0-9]+):.*# want: ([a-z0-9_]+)$/\1 \2/' | sort >"$tmp/want"
if diff "$tmp/want" "$tmp/got"; then
  echo "ok: every flagged line is wanted, and every wanted line is flagged"
else
  fail "flagged lines differ from the want comments (< wanted, > flagged)"
fi

# A rule nothing in tests/ trips could be one that never fires.
# shellcheck disable=SC2013 # rule names hold no spaces
for rule in $(sed -nE 's/^((deny|warn)_[a-z0-9_]+) contains .*/\1/p' "$here"/rules/*.rego | sort -u); do
  grep -q " $rule\$" "$tmp/want" || fail "$rule has no '# want: $rule' line in tests/"
done

mkdir "$tmp/clean" "$tmp/warn" "$tmp/broken"
cd "$tmp/clean"
printf 'resource "terraform_data" "x" {}\n' >main.tf
expect 0 "a clean directory passes"

cat >"$tmp/warn/rule.rego" <<'EOF'
package tflint

import rego.v1

warn_test contains tflint.issue("test", r.decl_range) if {
	some r in terraform.resources("terraform_data", {}, {})
}
EOF
export TERRAFORM_RULES_DIR="$tmp/warn"
expect 0 "a warning passes"
grep -q opa_warn_test "$tmp/out" || fail "the warning was not printed"

echo 'package tflint deny_x contains' >"$tmp/broken/rule.rego"
export TERRAFORM_RULES_DIR="$tmp/broken"
expect 1 "a rule that does not parse fails the check"

exit "$failed"
