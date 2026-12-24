mock_provider "google" {}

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
  workspace_backup_folder_paths = {
    first  = "backups/workspaces/example-a/"
    second = "backups/workspaces/example-b/"
    third  = "backups/workspaces/example-c/"
  }
}

run "root_accepts_a_separate_bucket" {
  command = plan

  variables {
    node_volume_identities = {
      example = {
        service_account_id  = "example-node-volume"
        bucket_name         = "example-node-volumes"
        folder_path         = "service/data/"
        public_certificates = { first = "-----BEGIN CERTIFICATE-----\nZXhhbXBsZQ==\n-----END CERTIFICATE-----\n" }
      }
    }
  }

  assert {
    condition     = length(nonsensitive(keys(var.node_volume_identities))) == 1
    error_message = "A bucket that no other module owns must be accepted."
  }
}

run "reject_artifact_bucket" {
  command = plan

  variables {
    node_volume_identities = {
      example = {
        service_account_id  = "example-node-volume"
        bucket_name         = "example-private-artifacts"
        folder_path         = "service/data/"
        public_certificates = { first = "-----BEGIN CERTIFICATE-----\nZXhhbXBsZQ==\n-----END CERTIFICATE-----\n" }
      }
    }
  }

  expect_failures = [var.node_volume_identities]
}

run "reject_asset_bucket" {
  command = plan

  variables {
    node_volume_identities = {
      example = {
        service_account_id  = "example-node-volume"
        bucket_name         = "example-assets"
        folder_path         = "service/data/"
        public_certificates = { first = "-----BEGIN CERTIFICATE-----\nZXhhbXBsZQ==\n-----END CERTIFICATE-----\n" }
      }
    }
  }

  expect_failures = [var.node_volume_identities]
}

run "reject_panel_backup_bucket" {
  command = plan

  variables {
    node_volume_identities = {
      example = {
        service_account_id  = "example-node-volume"
        bucket_name         = "example-panel"
        folder_path         = "service/data/"
        public_certificates = { first = "-----BEGIN CERTIFICATE-----\nZXhhbXBsZQ==\n-----END CERTIFICATE-----\n" }
      }
    }
    panel_backup_bucket_name = "example-panel"
  }

  expect_failures = [var.node_volume_identities]
}
