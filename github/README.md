# github

The settings of the GitHub organization's repositories, as code: repository settings, rulesets, environments (with
their branch policies and variables) and the repositories' Actions permissions.

## How it is used

- Applies are local, run by the organization owner with their own login (`export GITHUB_TOKEN="$(gh auth token)"`).
  CI does not apply this root.
- Secrets are never managed here, and no token, numeric ID, login, e-mail or domain is written in a tracked file.
- Organization settings (they need a billing e-mail), the 2FA requirement and code security configurations
  are not managed here.
- State lives in the state bucket under the prefix `github`, encrypted like the other roots.

## Private inputs

Set them in an untracked `*.local.tfvars` file (git-ignored) or as `TF_VAR_*`:

| Input | What |
|---|---|
| `release_app_id` | numeric ID of the release GitHub App (bypass actor of the release-tags ruleset) |
| `owner_user_id` | numeric ID of the owner's user (reviewer of the protected environments) |
| `state_bucket`, `state_kms_key_id` | the state bucket and its KMS key, as in the other roots |

## Imports

`imports.tf` holds the import blocks keyed by name. Blocks that need a numeric ID (rulesets, deployment policies)
are generated into the untracked `imports.local.tf` by `scripts/github-import-ids.sh` (read-only).

## CI

- `plan.yml` plans this root on pull requests that touch it (job `plan-github`), and `drift.yml` plans it weekly on
  `main` and opens an issue "Drift detected in github" when something differs (job `drift-github`). Both also run
  `scripts/github-settings-check.sh` and put its OK, FAIL and SKIP lines in the job summary; in the weekly run a FAIL
  fails the job.
- The jobs use a read-only GitHub App. Its ID and private key are read from Secret Manager with the planner's keyless
  identity and masked before anything else runs; nothing about the App is in GitHub secrets or variables.
- The owner's user ID, the release App's ID and every numeric ID are read at run time, masked before they are exported,
  and never printed. The plan is never printed or uploaded: the summary holds counts and addresses.
- CI never applies this root. `apply.yml` ignores these paths and only reminds that the owner applies by hand.
