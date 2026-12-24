#!/bin/sh
#
# Checks every Terraform directory under the current one against the rules in
# rules/. The GitHub Action (action.yml) and the pre-commit hook both run this.
#
# A deny_ rule fails the check. A warn_ rule prints and passes.
#
# Needs tflint 0.46 or newer, curl and unzip. The OPA plugin is downloaded once,
# straight from its release and checked against the digests below, instead of
# through `tflint --init`, which calls the GitHub API and so needs a token.
#
# Usage: terraform-rules/check.sh
#   TERRAFORM_RULES_DIR  read rules from another directory (used by the tests)

set -eu

# Bump the version and all four digests together, from the release's
# checksums.txt.
version=0.12.0
case "$(uname -s)/$(uname -m)" in
  Linux/x86_64) platform=linux_amd64 digest=ede6acc411522d658040d61c5f30a562c9f4ba74579665ef38602512d3d482f7 ;;
  Linux/aarch64 | Linux/arm64) platform=linux_arm64 digest=48172e3ed9b27400b7f35e611905ce653872d3ffc06b62590f3e02f229b388fd ;;
  Darwin/x86_64) platform=darwin_amd64 digest=4859c2c633d58c125159f1119aefbd4332f4864d0626311b19244195afa80926 ;;
  Darwin/arm64) platform=darwin_arm64 digest=7f334c61ddb3980b3ad8cc3e0660736b92293dacec1dfd153c24bf7d7301672e ;;
  *)
    echo "terraform-rules: no OPA plugin for $(uname -s)/$(uname -m)" >&2
    exit 1
    ;;
esac

here=$(cd "$(dirname "$0")" && pwd)
rules=${TERRAFORM_RULES_DIR:-$here/rules}

command -v tflint >/dev/null 2>&1 || {
  echo "terraform-rules: tflint is not installed" >&2
  exit 1
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

plugins=${TFLINT_PLUGIN_DIR:-$HOME/.tflint.d/plugins}
plugin=$plugins/github.com/terraform-linters/tflint-ruleset-opa/$version/tflint-ruleset-opa
if [ ! -x "$plugin" ]; then
  asset=tflint-ruleset-opa_$platform.zip
  curl -fsSL --retry 3 -o "$tmp/$asset" \
    "https://github.com/terraform-linters/tflint-ruleset-opa/releases/download/v$version/$asset"
  if command -v sha256sum >/dev/null 2>&1; then
    actual=$(sha256sum "$tmp/$asset")
  else
    actual=$(shasum -a 256 "$tmp/$asset")
  fi
  [ "${actual%% *}" = "$digest" ] || {
    echo "terraform-rules: $asset does not match its pinned digest" >&2
    exit 1
  }
  unzip -oq "$tmp/$asset" tflint-ruleset-opa -d "$tmp"
  chmod 0755 "$tmp/tflint-ruleset-opa"
  mkdir -p "$(dirname "$plugin")"
  mv "$tmp/tflint-ruleset-opa" "$plugin"
fi

# A config of its own, so the calling repository's .tflint.hcl neither changes
# these rules nor is changed by them.
cat >"$tmp/tflint.hcl" <<EOF
config {
  call_module_type = "none"
}
plugin "terraform" {
  enabled = false
}
plugin "opa" {
  enabled    = true
  version    = "$version"
  source     = "github.com/terraform-linters/tflint-ruleset-opa"
  policy_dir = "$rules"
}
EOF

status=0
tflint --recursive --config="$tmp/tflint.hcl" --format=compact \
  --minimum-failure-severity=error >"$tmp/out" || status=$?

if [ "${GITHUB_ACTIONS:-}" = true ]; then
  # file:line:col: Error - text  ->  an annotation on that line of the diff.
  sed -E \
    -e 's/^([^:]+):([0-9]+):([0-9]+): Error - (.*)$/::error file=\1,line=\2,col=\3::\4/' \
    -e 's/^([^:]+):([0-9]+):([0-9]+): (Warning|Notice) - (.*)$/::warning file=\1,line=\2,col=\3::\5/' \
    "$tmp/out"
else
  cat "$tmp/out"
fi

[ "$status" -ne 0 ] || echo "terraform-rules: passed"
exit "$status"
