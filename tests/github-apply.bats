#!/usr/bin/env bats
# scripts/github-apply.sh against stub gh and tofu on PATH: nothing here reaches GitHub or a backend.

bats_require_minimum_version 1.5.0

setup() {
  ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  D="$BATS_TEST_TMPDIR"
  mkdir -p "$D/bin" "$D/github"
  cp -r "$ROOT/scripts" "$D/scripts"
  export TOFU_LOG="$D/tofu.log"
  : > "$TOFU_LOG"
  cat > "$D/bin/gh" <<'STUB'
#!/usr/bin/env bash
case "$*" in
  "api orgs/lodestar-platform --jq .id") echo 9001 ;;
  "api orgs/lodestar-platform/repos --paginate --jq .[].id") echo 9002 ;;
  "api orgs/lodestar-platform/repos --paginate --jq .[].name") echo repo1 ;;
  "api orgs/lodestar-platform/members?role=admin --jq .[0].id") echo 9003 ;;
  "api repos/lodestar-platform/fullstack_template/actions/variables/RELEASE_APP_ID --jq .value") echo 9004 ;;
  "api repos/lodestar-platform/repo1/rulesets") exit 1 ;;
  "api repos/lodestar-platform/repo1/environments --jq"*) ;;
  *) echo "unexpected gh: $*" >&2; exit 1 ;;
esac
STUB
  cat > "$D/bin/tofu" <<'STUB'
#!/usr/bin/env bash
echo "$*" >> "$TOFU_LOG"
case "$*" in
  *" show "*) cat "$PLAN_JSON" ;;
  *" plan "*) for a in "$@"; do [[ "$a" == -out=* ]] && echo planfile > "${a#-out=}"; done ;;
esac
STUB
  chmod +x "$D/bin/gh" "$D/bin/tofu"
  export PLAN_JSON="$D/plan.json"
  echo '{"format_version":"1.2","resource_changes":[{"address":"module.repository[\"x\"].github_repository.this","type":"github_repository","change":{"actions":["update"]}}]}' > "$PLAN_JSON"
}

run_apply() { PATH="$D/bin:$PATH" GITHUB_TOKEN=tok-secret-123 run bash -c "printf '%s\n' \"\$1\" | \"$D/scripts/github-apply.sh\"" _ "$1"; }

@test "it refuses to start without GITHUB_TOKEN" {
  PATH="$D/bin:$PATH" run env -u GITHUB_TOKEN "$D/scripts/github-apply.sh"
  [ "$status" -ne 0 ]
  [ ! -s "$TOFU_LOG" ]
}

@test "typing apply applies only the saved plan file, in order, and prints no token or ID" {
  run_apply apply
  [ "$status" -eq 0 ]
  out="$output"
  grep -q '^Plan: 0 to add, 1 to change, 0 to destroy, 0 to replace\.$' <<<"$output"
  grep -q 'Type apply to apply this plan' <<<"$output"
  run ! grep -E '900[1-4]|tok-secret-123' <<<"$out"
  [ "$(grep -c . "$TOFU_LOG")" -eq 4 ]
  sed -n 1p "$TOFU_LOG" | grep -q ' init '
  sed -n 2p "$TOFU_LOG" | grep -q ' plan .*-out='
  sed -n 3p "$TOFU_LOG" | grep -q ' show '
  sed -n 4p "$TOFU_LOG" | grep -qE ' apply .* [^ ]+/plan$'
  run ! grep -q 'auto-approve' "$TOFU_LOG"
}

@test "any other answer applies nothing and exits 0" {
  for a in yes Apply "" "apply now"; do
    : > "$TOFU_LOG"
    run_apply "$a"
    [ "$status" -eq 0 ]
    run ! grep -q ' apply ' "$TOFU_LOG"
  done
}

@test "a policy hit exits non-zero before the prompt and applies nothing" {
  echo '{"format_version":"1.2","resource_changes":[{"address":"github_repository.x","type":"github_repository","change":{"actions":["delete"]}}]}' > "$PLAN_JSON"
  run_apply apply
  [ "$status" -eq 3 ]
  out="$output"
  grep -q 'github-destroy' <<<"$out"
  grep -q 'Policy: hit' <<<"$out"
  run ! grep -q 'Type apply' <<<"$out"
  run ! grep -q ' apply ' "$TOFU_LOG"
}

@test "the plan files are removed on exit" {
  TMPDIR="$D/tmp" ; mkdir -p "$TMPDIR"
  PATH="$D/bin:$PATH" GITHUB_TOKEN=t TMPDIR="$TMPDIR" run bash -c "echo no | \"$D/scripts/github-apply.sh\""
  [ "$status" -eq 0 ]
  [ -z "$(ls -A "$TMPDIR")" ]
}
