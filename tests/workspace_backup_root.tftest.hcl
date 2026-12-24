mock_provider "google" {}

variables {
  github_repository_owner = "example-owner"
  project_id              = "example-project"
  identity_pool_id        = "example-pool"
  identity_provider_id    = "example-provider"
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
    publisher = "serviceAccount:example-publisher-fa@example-project.iam.gserviceaccount.com"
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

run "root_accepts_more_than_two_workspace_backup_paths" {
  command = plan

  assert {
    condition     = toset(nonsensitive(output.workspace_backup_managed_folder_paths)) == toset(["backups/workspaces/example-a/", "backups/workspaces/example-b/", "backups/workspaces/example-c/"])
    error_message = "The root module must pass every configured workspace backup folder to the storage module."
  }
}

run "root_accepts_a_single_workspace_backup_path" {
  command = plan

  variables {
    workspace_backup_folder_paths = {
      only = "backups/workspaces/example-a/"
    }
  }

  assert {
    condition     = nonsensitive(output.workspace_backup_managed_folder_paths) == ["backups/workspaces/example-a/"]
    error_message = "The root module must accept a single workspace backup folder."
  }
}

run "root_rejects_duplicate_workspace_backup_paths" {
  command = plan

  variables {
    workspace_backup_folder_paths = {
      first  = "backups/workspaces/example-a/"
      second = "backups/workspaces/example-a/"
    }
  }

  expect_failures = [var.workspace_backup_folder_paths]
}

run "root_rejects_unscoped_workspace_backup_paths" {
  command = plan

  variables {
    workspace_backup_folder_paths = {
      first = "backups/other/example-a/"
    }
  }

  expect_failures = [var.workspace_backup_folder_paths]
}

run "root_rejects_more_workspace_backup_paths_than_conditional_binding_limit" {
  command = plan

  variables {
    workspace_backup_folder_paths = { for index in range(21) : "folder_${index}" => "backups/workspaces/example-${index}/" }
  }

  expect_failures = [var.workspace_backup_folder_paths]
}

run "root_accepts_workspace_backup_paths_up_to_conditional_binding_limit" {
  command = plan

  variables {
    workspace_backup_folder_paths = { for index in range(20) : "folder_${index}" => "backups/workspaces/example-${index}/" }
  }

  assert {
    condition     = length(nonsensitive(output.workspace_backup_managed_folder_paths)) == 20
    error_message = "The root module must accept twenty workspace backup folders."
  }
}

run "root_creates_an_isolated_backup_writer" {
  command = plan

  variables {
    isolated_backup_writers = {
      host = { service_account_id = "example-host-writer", folder_path = "backups/workspaces/example-host/" }
    }
  }

  assert {
    condition     = keys(nonsensitive(output.isolated_backup_writer_service_accounts)) == ["host"] && !contains(nonsensitive(output.workspace_backup_managed_folder_paths), "backups/workspaces/example-host/")
    error_message = "The root module must pass isolated writers through and keep their folders out of the shared writer's list."
  }
}

run "root_rejects_an_isolated_writer_on_a_shared_folder" {
  command = plan

  variables {
    isolated_backup_writers = {
      host = { service_account_id = "example-host-writer", folder_path = "backups/workspaces/example-a/" }
    }
  }

  expect_failures = [var.isolated_backup_writers]
}

run "root_rejects_an_isolated_writer_with_another_identity" {
  command = plan

  variables {
    loki_service_account_id = "example-loki-writer"
    isolated_backup_writers = {
      host = { service_account_id = "example-loki-writer", folder_path = "backups/workspaces/example-host/" }
    }
  }

  expect_failures = [var.isolated_backup_writers]
}
