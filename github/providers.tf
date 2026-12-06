# The token comes from the environment (GITHUB_TOKEN, e.g. `export GITHUB_TOKEN="$(gh auth token)"`); it is never written here.
provider "github" {
  owner = var.org
}
