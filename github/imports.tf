# Import blocks keyed by name only. The ones that need a numeric ID (rulesets, deployment policies) are generated
# into the untracked imports.local.tf by scripts/github-import-ids.sh. The blocks do nothing once the resources
# are in state; they may stay.

locals {
  environment_imports = merge([
    for repo, v in local.repositories : { for env in keys(try(v.environments, {})) : "${repo}:${env}" => { repo = repo, env = env } }
  ]...)
}

import {
  for_each = local.repositories
  to       = module.repository[each.key].github_repository.this
  id       = each.key
}

import {
  for_each = local.repositories
  to       = module.repository[each.key].github_actions_repository_permissions.this[0]
  id       = each.key
}

import {
  for_each = local.environment_imports
  to       = module.repository[each.value.repo].github_repository_environment.this[each.value.env]
  id       = each.key
}
