# Empty containers for the read-only GitHub App that the github root uses to read the repository settings.
# The values are added by hand with `gcloud secrets versions add` and never go through OpenTofu (they would land
# in state), so there is no secret version resource here.
locals {
  github_app_secrets = ["lodestar-github-app-id", "lodestar-github-key"]

  # The read-only planner (bootstrap, modules/gcp-ci-planner) is the identity of both the plan and the drift
  # workflows (the GCP_CI_SA secret); its account id is fixed by the module.
  ci_planner_member = "serviceAccount:tofu-planner@${var.project_id}.iam.gserviceaccount.com"
}

resource "google_secret_manager_secret" "github_app" {
  # checkov:skip=CKV_GCP_82:deletion protection is not part of the hand-built secrets pattern
  # checkov:skip=CKV_GCP_83:Google-managed encryption, as the app secrets
  # checkov:skip=CKV2_GCP_20:rotation is done by hand by adding a version
  for_each = toset(local.github_app_secrets)

  project   = var.project_id
  secret_id = each.key

  replication {
    user_managed {
      replicas {
        location = var.region
      }
    }
  }
}

# Secret-level grants (not project-level): only the planner reads these two secrets.
resource "google_secret_manager_secret_iam_member" "github_app_ci_planner" {
  for_each = google_secret_manager_secret.github_app

  project   = var.project_id
  secret_id = each.value.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = local.ci_planner_member
}
