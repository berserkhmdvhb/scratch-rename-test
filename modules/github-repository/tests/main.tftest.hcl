# Mock-provider tests: no credentials, no API calls.
mock_provider "github" {}

variables {
  name = "r"
  repository = {
    visibility = "public"
    security   = { secret_scanning = true, push_protection = true }
    rulesets = {
      main = {
        target  = "branch"
        include = ["~DEFAULT_BRANCH"]
        rules   = { pull_request_merge_methods = ["squash"], required_checks = ["CI OK"] }
      }
    }
    environments = {
      prod = { reviewers_owner = true, wait_timer = 5, branch_patterns = ["main"], tag_patterns = ["v*"] }
    }
    allowed_action_patterns = ["actions/checkout@*"]
  }
  owner_user_id = 1
}

run "plan_shape" {
  command = plan

  assert {
    condition     = join(",", output.ruleset_names) == "main"
    error_message = "one ruleset named main"
  }
  assert {
    condition     = length(github_repository_environment_deployment_policy.this) == 2
    error_message = "one policy per pattern"
  }
  assert {
    condition     = github_repository.this.archive_on_destroy == true
    error_message = "a destroy archives"
  }
  assert {
    condition     = length(github_actions_repository_permissions.this) == 1
    error_message = "permissions managed when patterns are given"
  }
}

run "private_free_repository_has_no_extras" {
  command = plan

  variables {
    repository = { visibility = "private" }
  }

  assert {
    condition     = length(github_repository_ruleset.this) == 0 && length(github_actions_repository_permissions.this) == 0
    error_message = "no rulesets, no permissions by default"
  }
}

run "bad_visibility_refused" {
  command = plan

  variables {
    repository = { visibility = "internal" }
  }

  expect_failures = [var.repository]
}
