mock_provider "google" {}

override_resource {
  override_during = plan
  target          = module.github-identity-federation.module.federated-github-user["package_reader"].google_service_account.federated-user
  values = {
    email = "example-reader-fa@example-project.iam.gserviceaccount.com"
    name  = "projects/example-project/serviceAccounts/example-reader-fa@example-project.iam.gserviceaccount.com"
  }
}

variables {
  github_repository_owner                 = "example-owner"
  project_id                              = "example-project"
  identity_pool_id                        = "example-pool"
  identity_provider_id                    = "example-provider"
  artifact_bucket_name                    = "example-private-artifacts"
  artifact_bucket_location                = "example-region1"
  artifact_bucket_writers                 = {}
  cluster_artifact_registry_location      = "example-region1"
  cluster_artifact_registry_repository_id = "example-images"
  python_artifact_registry_location       = "example-region1"
  python_artifact_registry_repository_id  = "example-python"
  loki_storage_folder_path                = ""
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
  github_image_publisher = {
    federated_user_key             = "publisher"
    workload_identity_provider_id  = "example-publisher"
    repository                     = "example-owner/example-publisher"
    repository_id                  = "1412600981"
    workflow_path                  = ".github/workflows/image.yml"
    trusted_workflow_path          = ".github/workflows/publish-image.yml"
    retain_general_provider_access = true
  }
  federated_github_users = {
    publisher = {
      name                 = "example-publisher-fa"
      display_name         = "Example Publisher"
      description          = "publishes images to the private registry"
      allowed-repositories = ["example-owner/example-publisher"]
    }
    secrets = {
      name                 = "secrets"
      display_name         = "Existing identity"
      description          = "Existing identity"
      allowed-repositories = ["example-owner/example-secrets"]
    }
    package_reader = {
      name                 = "example-reader-fa"
      display_name         = "Package reader"
      description          = "Reads private packages"
      allowed-repositories = ["example-owner/example-consumer"]
    }
  }
  python_artifact_registry_federated_readers = ["package_reader"]
  cluster_artifact_registry_writers = {
    publisher = "serviceAccount:example-publisher-fa@example-project.iam.gserviceaccount.com"
  }
}

run "dedicated_reader_is_connected_without_writer_grant" {
  command = plan
  assert {
    condition     = length(google_artifact_registry_repository_iam_member.python_federated_reader) == 1 && google_artifact_registry_repository_iam_member.python_federated_reader["package_reader"].role == "roles/artifactregistry.reader" && google_artifact_registry_repository_iam_member.python_federated_reader["package_reader"].repository == var.python_artifact_registry_repository_id
    error_message = "The selected federation account must become a Python repository reader."
  }
}

run "disabled_by_default" {
  command = plan
  variables {
    python_artifact_registry_federated_readers = []
  }
  assert {
    condition     = length(google_artifact_registry_repository_iam_member.python_federated_reader) == 0
    error_message = "An empty selection must preserve existing deployments."
  }
}

run "reject_unknown_account" {
  command = plan
  variables {
    python_artifact_registry_federated_readers = ["missing"]
  }
  expect_failures = [var.python_artifact_registry_federated_readers]
}

run "reject_secrets_identity" {
  command = plan
  variables {
    python_artifact_registry_federated_readers = ["secrets"]
  }
  expect_failures = [var.python_artifact_registry_federated_readers]
}

run "reject_existing_reader_under_different_alias" {
  command = plan
  variables {
    python_artifact_registry_readers = { legacy_reader = "serviceAccount:example-reader-fa@example-project.iam.gserviceaccount.com" }
  }
  expect_failures = [google_artifact_registry_repository_iam_member.python_federated_reader]
}

run "reject_python_writer_under_different_alias" {
  command = plan
  variables {
    python_artifact_registry_writers = { publisher = "serviceAccount:example-reader-fa@example-project.iam.gserviceaccount.com" }
  }
  expect_failures = [google_artifact_registry_repository_iam_member.python_federated_reader]
}

run "reject_image_writer_under_different_alias" {
  command = plan
  variables {
    cluster_artifact_registry_writers = {
      publisher       = "serviceAccount:example-publisher-fa@example-project.iam.gserviceaccount.com"
      image_publisher = "serviceAccount:example-reader-fa@example-project.iam.gserviceaccount.com"
    }
  }
  expect_failures = [google_artifact_registry_repository_iam_member.python_federated_reader]
}

run "reject_bucket_writer_under_different_alias" {
  command = plan
  variables {
    artifact_bucket_writers = { uploader = "serviceAccount:example-reader-fa@example-project.iam.gserviceaccount.com" }
  }
  expect_failures = [google_artifact_registry_repository_iam_member.python_federated_reader]
}

run "reject_asset_connector_tenant_writer_under_different_alias" {
  command = plan
  variables {
    asset_connector_tenants = {
      example-app = {
        writers = ["serviceAccount:example-reader-fa@example-project.iam.gserviceaccount.com"]
      }
    }
  }
  expect_failures = [google_artifact_registry_repository_iam_member.python_federated_reader]
}

run "reject_wallet_signer_under_different_alias" {
  command = plan
  variables {
    wallet_signer_service_account_id = "example-wallet-signing"
    wallet_signer_members            = ["serviceAccount:example-reader-fa@example-project.iam.gserviceaccount.com"]
  }
  expect_failures = [google_artifact_registry_repository_iam_member.python_federated_reader]
}

run "reject_null_alias" {
  command = plan
  variables {
    python_artifact_registry_federated_readers = [null]
  }
  expect_failures = [var.python_artifact_registry_federated_readers]
}

run "reject_empty_alias" {
  command = plan
  variables {
    python_artifact_registry_federated_readers = [""]
  }
  expect_failures = [var.python_artifact_registry_federated_readers]
}

run "reject_wrong_owner" {
  command = plan
  variables {
    github_repository_owner = "different-owner"
  }
  expect_failures = [var.python_artifact_registry_federated_readers]
}

run "reject_multiple_repositories" {
  command = plan
  variables {
    federated_github_users = {
      publisher = {
        name                 = "example-publisher-fa"
        display_name         = "Example Publisher"
        description          = "publishes images to the private registry"
        allowed-repositories = ["example-owner/example-publisher"]
      }
      secrets = {
        name                 = "secrets"
        display_name         = "Existing"
        description          = "Existing"
        allowed-repositories = ["example-owner/example-secrets"]
      }
      package_reader = {
        name                 = "example-reader-fa"
        display_name         = "Reader"
        description          = "Reader"
        allowed-repositories = ["example-owner/example-consumer", "example-owner/other-consumer"]
      }
    }
  }
  expect_failures = [var.python_artifact_registry_federated_readers]
}

run "independent_operator_grants_remain_valid" {
  command = plan
  variables {
    python_artifact_registry_writers = { operator = "user:operator@example.com" }
    python_artifact_registry_readers = { operator = "user:operator@example.com" }
    cluster_artifact_registry_writers = {
      publisher = "serviceAccount:example-publisher-fa@example-project.iam.gserviceaccount.com"
      other     = "serviceAccount:other-publisher@example-project.iam.gserviceaccount.com"
    }
    artifact_bucket_writers = { uploader = "serviceAccount:other-uploader@example-project.iam.gserviceaccount.com" }
  }
  assert {
    condition     = length(google_artifact_registry_repository_iam_member.python_federated_reader) == 1
    error_message = "Independent principals must retain their existing grants."
  }
}
