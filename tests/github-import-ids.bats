#!/usr/bin/env bats
# scripts/github-import-ids.sh against a stub gh on PATH: nothing here reaches GitHub.

setup() {
  ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  D="$BATS_TEST_TMPDIR"
  mkdir -p "$D/s" "$D/github" "$D/bin"
  cp "$ROOT/scripts/github-import-ids.sh" "$D/s/"
  cat > "$D/bin/gh" <<'STUB'
#!/usr/bin/env bash
case "$*" in
  "api orgs/o/repos"*) printf 'infra\ndeploy\n' ;;
  "api repos/o/infra/rulesets") echo '[{"id":111,"name":"main"}]' ;;
  "api repos/o/deploy/rulesets") echo '{"message":"Upgrade"}'; exit 1 ;;
  "api repos/o/infra/environments --jq"*) printf 'prod\ngithub-pages\n' ;;
  "api repos/o/infra/environments/prod/deployment-branch-policies") echo '{"branch_policies":[{"id":222,"type":"branch","name":"main"}]}' ;;
  "api repos/o/deploy/environments --jq"*) ;;
  *) echo "unexpected: $*" >&2; exit 1 ;;
esac
STUB
  chmod +x "$D/bin/gh"
}

@test "writes ruleset and deployment-policy imports, skips 403 repositories and github-pages" {
  PATH="$D/bin:$PATH" run "$D/s/github-import-ids.sh" o
  [ "$status" -eq 0 ]
  [ "$output" = "wrote 2 import blocks" ]
  f="$D/github/imports.local.tf"
  grep -qF 'to = module.repository["infra"].github_repository_ruleset.this["main"]' "$f"
  grep -qF 'id = "infra:111"' "$f"
  grep -qF 'github_repository_environment_deployment_policy.this["prod/branch/main"]' "$f"
  grep -qF 'id = "infra:prod:222"' "$f"
}
