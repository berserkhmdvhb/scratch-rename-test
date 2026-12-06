output "repository_name" {
  description = "The repository's name."
  value       = github_repository.this.name
}

output "ruleset_names" {
  description = "Names of the rulesets on the repository."
  value       = sort(keys(local.r.rulesets))
}
