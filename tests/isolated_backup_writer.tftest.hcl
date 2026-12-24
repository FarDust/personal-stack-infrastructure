mock_provider "google" {}

override_resource {
  target          = google_service_account.isolated_backup_writer["host"]
  override_during = plan
  values = {
    email = "example-host-writer@example-project.iam.gserviceaccount.com"
  }
}

override_resource {
  target          = google_service_account.isolated_backup_writer["sibling"]
  override_during = plan
  values = {
    email = "example-sibling-writer@example-project.iam.gserviceaccount.com"
  }
}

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
    first = "backups/workspaces/example-a/"
  }
  isolated_backup_writers = {
    host = {
      service_account_id = "example-host-writer"
      folder_path        = "backups/workspaces/example-host/"
    }
    sibling = {
      service_account_id = "example-sibling-writer"
      folder_path        = "backups/workspaces/example-host-2/"
    }
  }
}

run "isolated_writer_reaches_only_its_own_folder" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  assert {
    condition = {
      for key, grant in google_storage_managed_folder_iam_member.isolated_backup : key => join("|", [grant.bucket, grant.managed_folder, grant.role, grant.member])
      } == {
      host_reader     = "example-private-artifacts|backups/workspaces/example-host/|roles/storage.objectViewer|serviceAccount:example-host-writer@example-project.iam.gserviceaccount.com"
      host_creator    = "example-private-artifacts|backups/workspaces/example-host/|roles/storage.objectCreator|serviceAccount:example-host-writer@example-project.iam.gserviceaccount.com"
      sibling_reader  = "example-private-artifacts|backups/workspaces/example-host-2/|roles/storage.objectViewer|serviceAccount:example-sibling-writer@example-project.iam.gserviceaccount.com"
      sibling_creator = "example-private-artifacts|backups/workspaces/example-host-2/|roles/storage.objectCreator|serviceAccount:example-sibling-writer@example-project.iam.gserviceaccount.com"
    }
    error_message = "Each isolated writer must read and create objects in exactly its own folder."
  }

  assert {
    condition = {
      for key, grant in google_project_iam_member.isolated_backup_lock_deleter : key => join("|", [grant.member, grant.condition[0].expression])
      } == {
      host    = "serviceAccount:example-host-writer@example-project.iam.gserviceaccount.com|resource.type == \"storage.googleapis.com/Object\" && resource.name.startsWith(\"projects/_/buckets/example-private-artifacts/objects/backups/workspaces/example-host/locks/\")"
      sibling = "serviceAccount:example-sibling-writer@example-project.iam.gserviceaccount.com|resource.type == \"storage.googleapis.com/Object\" && resource.name.startsWith(\"projects/_/buckets/example-private-artifacts/objects/backups/workspaces/example-host-2/locks/\")"
    }
    error_message = "Deletion must be restricted to each writer's own locks/ prefix, also when folder names share a prefix."
  }

  assert {
    condition     = alltrue([for folder in values(google_storage_managed_folder.isolated_backup) : folder.deletion_policy == "PREVENT" && !folder.force_destroy])
    error_message = "Isolated folders must be protected from Terraform deletion."
  }

  assert {
    condition     = keys(google_storage_managed_folder.workspace_backup) == ["first"] && alltrue([for grant in concat(values(google_storage_managed_folder_iam_member.workspace_backup_reader), values(google_storage_managed_folder_iam_member.workspace_backup_creator)) : grant.managed_folder == "backups/workspaces/example-a/" && grant.member == "serviceAccount:workspace-backup-writer@example-project.iam.gserviceaccount.com"])
    error_message = "The shared folder must stay reserved for the shared writer."
  }
}

run "no_isolated_writers_by_default" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  variables {
    isolated_backup_writers = {}
  }

  assert {
    condition     = length(google_service_account.isolated_backup_writer) == 0 && length(google_storage_managed_folder.isolated_backup) == 0 && length(google_storage_managed_folder_iam_member.isolated_backup) == 0 && length(google_project_iam_member.isolated_backup_lock_deleter) == 0
    error_message = "The default must create no isolated identity, folder or grant."
  }
}

run "rejects_a_folder_shared_with_the_workspace_writer" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  variables {
    isolated_backup_writers = {
      host = { service_account_id = "example-host-writer", folder_path = "backups/workspaces/example-a/" }
    }
  }

  expect_failures = [var.isolated_backup_writers]
}

run "rejects_one_identity_for_two_folders" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  variables {
    isolated_backup_writers = {
      one = { service_account_id = "example-host-writer", folder_path = "backups/workspaces/example-b/" }
      two = { service_account_id = "example-host-writer", folder_path = "backups/workspaces/example-c/" }
    }
  }

  expect_failures = [var.isolated_backup_writers]
}

run "rejects_the_workspace_writer_identity" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  variables {
    isolated_backup_writers = {
      host = { service_account_id = "workspace-backup-writer", folder_path = "backups/workspaces/example-host/" }
    }
  }

  expect_failures = [var.isolated_backup_writers]
}

run "rejects_a_path_outside_the_backup_root" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  variables {
    isolated_backup_writers = {
      host = { service_account_id = "example-host-writer", folder_path = "backups/" }
    }
  }

  expect_failures = [var.isolated_backup_writers]
}

run "requires_the_shared_lock_role" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  variables {
    workspace_backup_folder_paths = {}
  }

  expect_failures = [var.isolated_backup_writers]
}

run "rejects_one_folder_for_two_identities" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  variables {
    isolated_backup_writers = {
      one = { service_account_id = "example-one-writer", folder_path = "backups/workspaces/example-b/" }
      two = { service_account_id = "example-two-writer", folder_path = "backups/workspaces/example-b/" }
    }
  }

  expect_failures = [var.isolated_backup_writers]
}

run "rejects_an_alias_too_long_for_the_condition_title" {
  command = plan

  module {
    source = "./configs/workspace-backup-storage"
  }

  variables {
    isolated_backup_writers = {
      (join("", [for index in range(41) : "a"])) = { service_account_id = "example-host-writer", folder_path = "backups/workspaces/example-b/" }
    }
  }

  expect_failures = [var.isolated_backup_writers]
}
