mock_provider "google" {}

override_resource {
  target          = google_service_account.workspace_backup_writer
  override_during = plan
  values = {
    email = "workspace-backup-writer@example-project.iam.gserviceaccount.com"
  }
}

variables {
  project_id           = "example-project"
  artifact_bucket_name = "example-private-artifacts"
  workspace_backup_folder_paths = {
    first  = "backups/workspaces/example-a/"
    second = "backups/workspaces/example-b/"
    third  = "backups/workspaces/example-c/"
  }
}

run "workspace_backup_writer_is_folder_scoped" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  assert {
    condition     = length(google_storage_managed_folder.workspace_backup) == 3 && alltrue([for folder in values(google_storage_managed_folder.workspace_backup) : folder.deletion_policy == "PREVENT" && !folder.force_destroy])
    error_message = "Workspace backup managed folders must be protected from Terraform deletion."
  }

  assert {
    condition     = keys(google_storage_managed_folder.workspace_backup) == ["first", "second", "third"] && google_storage_managed_folder.workspace_backup["third"].name == "backups/workspaces/example-c/"
    error_message = "Managed folders must be addressed by their stable alias so adding a folder leaves existing addresses unchanged."
  }

  assert {
    condition     = length(google_storage_managed_folder_iam_member.workspace_backup_reader) == 3 && alltrue([for key, grant in google_storage_managed_folder_iam_member.workspace_backup_reader : grant.role == "roles/storage.objectViewer" && grant.bucket == "example-private-artifacts" && grant.managed_folder == google_storage_managed_folder.workspace_backup[key].name && grant.member == "serviceAccount:workspace-backup-writer@example-project.iam.gserviceaccount.com"])
    error_message = "The writer must receive reader access only at each managed backup folder."
  }

  assert {
    condition     = length(google_storage_managed_folder_iam_member.workspace_backup_creator) == 3 && alltrue([for key, grant in google_storage_managed_folder_iam_member.workspace_backup_creator : grant.role == "roles/storage.objectCreator" && grant.bucket == "example-private-artifacts" && grant.managed_folder == google_storage_managed_folder.workspace_backup[key].name && grant.member == "serviceAccount:workspace-backup-writer@example-project.iam.gserviceaccount.com"])
    error_message = "The writer must receive creator access only at each managed backup folder."
  }

  assert {
    condition     = length(google_project_iam_member.workspace_backup_lock_deleter) == 3 && google_project_iam_custom_role.workspace_backup_lock_deleter[0].permissions == toset(["storage.objects.delete"]) && alltrue([for grant in values(google_project_iam_member.workspace_backup_lock_deleter) : startswith(grant.condition[0].expression, "resource.type == \"storage.googleapis.com/Object\" && resource.name.startsWith(\"projects/_/buckets/example-private-artifacts/objects/backups/workspaces/") && endswith(grant.condition[0].expression, "/locks/\")")])
    error_message = "Only the custom delete permission may be granted, and only to Restic lock prefixes."
  }

  assert {
    condition = alltrue([for key, path in {
      first  = "backups/workspaces/example-a/"
      second = "backups/workspaces/example-b/"
      third  = "backups/workspaces/example-c/"
    } : google_project_iam_member.workspace_backup_lock_deleter[key].condition[0].expression == "resource.type == \"storage.googleapis.com/Object\" && resource.name.startsWith(\"projects/_/buckets/example-private-artifacts/objects/${path}locks/\")"])
    error_message = "Each lock-delete binding must be restricted to its own folder's root locks/ prefix."
  }
}

run "accepts_a_single_workspace_backup_path" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  variables {
    workspace_backup_folder_paths = {
      only = "backups/workspaces/example-a/"
    }
  }

  assert {
    condition     = length(google_storage_managed_folder.workspace_backup) == 1 && length(google_project_iam_member.workspace_backup_lock_deleter) == 1
    error_message = "One configured path must yield one managed folder and one lock-delete binding."
  }
}

run "disabled_without_workspace_backup_paths" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  variables {
    workspace_backup_folder_paths = {}
  }

  assert {
    condition     = length(google_service_account.workspace_backup_writer) == 0 && length(google_project_iam_custom_role.workspace_backup_lock_deleter) == 0 && length(google_storage_managed_folder.workspace_backup) == 0 && length(google_storage_managed_folder_iam_member.workspace_backup_reader) == 0 && length(google_storage_managed_folder_iam_member.workspace_backup_creator) == 0 && length(google_project_iam_member.workspace_backup_lock_deleter) == 0
    error_message = "An empty path map must create no writer identity, role, folders or grants."
  }
}

run "rejects_unscoped_workspace_backup_paths" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  variables {
    workspace_backup_folder_paths = {
      first  = "backups/workspaces/example-a/"
      second = "backups/other/example-b/"
    }
  }

  expect_failures = [var.workspace_backup_folder_paths]
}

run "rejects_workspace_backup_paths_without_trailing_slash" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  variables {
    workspace_backup_folder_paths = {
      only = "backups/workspaces/example-a"
    }
  }

  expect_failures = [var.workspace_backup_folder_paths]
}

run "rejects_duplicate_workspace_backup_paths" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  variables {
    workspace_backup_folder_paths = {
      first  = "backups/workspaces/example-a/"
      second = "backups/workspaces/example-a/"
      third  = "backups/workspaces/example-c/"
    }
  }

  expect_failures = [var.workspace_backup_folder_paths]
}

run "rejects_more_workspace_backup_paths_than_conditional_binding_limit" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  variables {
    workspace_backup_folder_paths = { for index in range(21) : "folder_${index}" => "backups/workspaces/example-${index}/" }
  }

  expect_failures = [var.workspace_backup_folder_paths]
}

run "accepts_workspace_backup_paths_up_to_conditional_binding_limit" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  variables {
    workspace_backup_folder_paths = { for index in range(20) : "folder_${index}" => "backups/workspaces/example-${index}/" }
  }

  assert {
    condition     = length(google_project_iam_member.workspace_backup_lock_deleter) == 20
    error_message = "Twenty folders must each receive one lock-delete binding."
  }
}
