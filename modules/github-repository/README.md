# github-repository

One GitHub repository with its settings, rulesets, environments (and their branch and tag policies) and Actions
permissions. Used by `github/` once per repository.

- `name` and `repository` (an object; the defaults are the live values of the managed repositories), `owner_user_id`
  (only for environments with `reviewers_owner`).
- Rulesets are per repository (a private repository on the Free plan cannot hold any: give it none).
- `archive_on_destroy = true` and `prevent_destroy` on the repository: a destroy archives, and a plan that would
  delete it fails. `scripts/ci-plan-policy.sh` also refuses a delete or replace of a repository, ruleset or environment.
- `lifecycle { ignore_changes = [pages] }`: the import does not read the Pages block, so declaring it always diffs.
  `pages_build_type = "workflow"` only matters when the repository is created.

Outputs: `repository_name`, `ruleset_names`.
