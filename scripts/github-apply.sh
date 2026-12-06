#!/usr/bin/env bash
# The owner's local apply of the github/ root, behind the same policy guard CI uses on plans.
#
# Usage: GITHUB_TOKEN=<short-lived, org-scoped write token> scripts/github-apply.sh   (or: make github-apply)
# Also needs the state inputs as TF_VAR_state_bucket and TF_VAR_state_kms_key_id (or github/*.local.tfvars) and your
# own cloud login for the state. Steps: derive the private inputs (scripts/ci-github-inputs.sh, masked and never
# printed), generate the import blocks, init, plan to a temporary file, run scripts/ci-plan-policy.sh on the plan JSON
# (every ALLOW_* false), print the counts and the policy result. A policy hit exits 3 before anything is applied.
# Otherwise it asks `Type apply to apply this plan:` and applies only the saved plan file on exactly `apply`;
# any other answer exits 0 and applies nothing. The plan files are removed on exit. No token or ID is printed.
set -Eeuo pipefail

: "${GITHUB_TOKEN:?export GITHUB_TOKEN (a short-lived, org-scoped write token) first}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(dirname "$here")"
work="$(mktemp -d "${TMPDIR:-/tmp}/github-apply.XXXXXX")"
trap 'rm -rf "$work"' EXIT
export GH_TOKEN="$GITHUB_TOKEN"
for v in ALLOW_DESTROY ALLOW_GITHUB_DESTROY ALLOW_PRIVILEGED_IAM ALLOW_IDENTITY_CHANGE; do export "$v=false"; done

# The private inputs: the CI script writes TF_VAR_* lines to $GITHUB_ENV; read them back without printing.
GITHUB_ENV="$work/env" "$here/ci-github-inputs.sh" >/dev/null
while IFS='=' read -r k v; do export "$k=$v"; done <"$work/env"

"$here/github-import-ids.sh" >/dev/null
tofu -chdir="$root/github" init -no-color -input=false >/dev/null
tofu -chdir="$root/github" plan -no-color -input=false -out="$work/plan" >/dev/null
tofu -chdir="$root/github" show -no-color -json "$work/plan" >"$work/plan.json"

jq -r '[(.resource_changes // [])[] | .change.actions] as $a
  | def n(f): [$a[] | select(f)] | length;
  "Plan: \(n(. == ["create"])) to add, \(n(. == ["update"])) to change, \(n(. == ["delete"])) to destroy, \(n(. == ["delete", "create"] or . == ["create", "delete"])) to replace."' "$work/plan.json"

code=0
"$here/ci-plan-policy.sh" "$work/plan.json" "$work/policy.md" >/dev/null || code=$?
cat "$work/policy.md"
if [[ "$code" -ne 0 ]]; then
  echo "Policy: hit; nothing was applied."
  exit "$code"
fi
echo "Policy: no hits."

printf "Type apply to apply this plan: "
read -r answer || answer=""
echo
if [[ "$answer" != apply ]]; then echo "Not applied."; exit 0; fi
tofu -chdir="$root/github" apply -no-color -input=false "$work/plan" >/dev/null
echo "Applied."
