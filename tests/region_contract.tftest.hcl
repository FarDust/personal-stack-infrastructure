mock_provider "google" {}
mock_provider "google-beta" {}
mock_provider "google" {
  alias = "bootstrap"
}

variables {
  github_repository_owner = "example-owner"
  project_id              = "example-project"
  identity_pool_id        = "example-pool"
  identity_provider_id    = "example-provider"
  federated_github_users = {
    secrets = {
      name                 = "example"
      display_name         = "Example"
      description          = "validates root composition"
      allowed-repositories = ["example-owner/example-repository"]
    }
  }
  artifact_bucket_name                    = "example-private-artifacts"
  artifact_bucket_location                = "US-CENTRAL1"
  artifact_bucket_writers                 = {}
  asset_connector_tailscale_client_id     = "example-client-id"
  asset_connector_region                  = "us-west1"
  asset_connector_zone                    = "us-west1-b"
  asset_connector_bucket_name             = "example-assets"
  asset_connector_cors_origin             = "https://app.example.test"
  asset_connector_tailscale_version       = "1.0.0"
  asset_connector_tailscale_sha256        = "0000000000000000000000000000000000000000000000000000000000000000"
  asset_connector_caddy_version           = "2.0.0"
  asset_connector_caddy_sha512            = "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"
  asset_connector_rclone_version          = "v1.0.0"
  asset_connector_rclone_sha256           = "0000000000000000000000000000000000000000000000000000000000000000"
  asset_connector_tenants                 = { example-app = { writers = [] } }
  cluster_artifact_registry_location      = "example-region1"
  cluster_artifact_registry_repository_id = "example-image-repo"
  python_artifact_registry_location       = "example-region1"
  python_artifact_registry_repository_id  = "example-python-repo"
  cluster_artifact_registry_writers = {
    publisher = "serviceAccount:publisher@example-project.iam.gserviceaccount.com"
  }
  cluster_artifact_registry_readers = {
    cluster = "serviceAccount:cluster@example-project.iam.gserviceaccount.com"
  }
}

run "accept_valid_region" {
  command = plan
  assert {
    condition     = length(module.mobile_push) == 0 && output.mobile_push_android_app_id == null
    error_message = "The root composition must provision no notification project by default."
  }
  assert {
    condition     = nonsensitive(output.dvc_base_url) == "gs://example-private-artifacts/dvc"
    error_message = "The root module must expose the shared DVC namespace."
  }
  assert {
    condition     = nonsensitive(module.github-identity-federation.federated-github-users["secrets"].iam_binding_count) == 0 && nonsensitive(module.github-identity-federation.federated-github-users["secrets"].iam_member_count) == 1
    error_message = "The root module must use the shared module's modern IAM member default."
  }
  assert {
    condition     = nonsensitive(module.github-identity-federation.federated-github-users["secrets"].federated-user.account_id) == "example-federated-user"
    error_message = "Switching IAM ownership must preserve the existing compatible account name."
  }
  assert {
    condition     = nonsensitive(module.github-identity-federation.owner_condition) == "attribute.repository_owner == \"example-owner\"\n" && issensitive(module.github-identity-federation.owner_condition)
    error_message = "The root module must preserve the exact sensitive owner condition."
  }
  assert {
    condition     = nonsensitive(output.cluster_artifact_registry_repository_url) == "example-region1-docker.pkg.dev/example-project/example-image-repo" && issensitive(output.cluster_artifact_registry_repository_url)
    error_message = "The root module must expose the private cluster image repository URL as a sensitive output."
  }
}

run "reject_invalid_region" {
  command = plan
  variables {
    artifact_bucket_location = "not-a-region"
  }
  expect_failures = [var.artifact_bucket_location]
}

run "modern_multiple_repositories_and_account_name" {
  command = plan
  variables {
    federated_github_users = {
      secrets = {
        name                 = "example-fa"
        display_name         = "Example"
        description          = "validates modern composition"
        allowed-repositories = ["example-owner/first", "example-owner/second"]
      }
    }
  }
  assert {
    condition     = nonsensitive(module.github-identity-federation.federated-github-users["secrets"].iam_binding_count) == 0 && nonsensitive(module.github-identity-federation.federated-github-users["secrets"].iam_member_count) == 2
    error_message = "Each repository must use its own additive IAM member, without authoritative bindings."
  }
  assert {
    condition     = nonsensitive(module.github-identity-federation.federated-github-users["secrets"].federated-user.account_id) == "example-fa"
    error_message = "Modern account names must not receive the legacy suffix."
  }
}
