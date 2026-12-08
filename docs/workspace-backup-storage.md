# Workspace Backup Storage

`configs/workspace-backup-storage` creates a dedicated writer identity and one protected Cloud Storage managed folder per configured path. Folder paths are sensitive Terraform Cloud input, not repository configuration.

## Contract

- `workspace_backup_folder_paths` maps aliases to one or more distinct paths under `backups/workspaces/`, each with a trailing slash. An empty map disables the module. Resource addresses are keyed by alias, so keep existing aliases unchanged when adding a folder; renaming an alias replaces that folder's grants and fails on the folder's `PREVENT` deletion policy.
- The writer receives `roles/storage.objectViewer` and `roles/storage.objectCreator` on each managed folder.
- A project custom role grants only `storage.objects.delete`; conditional project bindings restrict it to each folder's `locks/` prefix.
- The module never creates a service-account key. Key custody and runner configuration remain external to Terraform state.

## Operating Gates

- Verify an actual restore before scheduling backups.
- Use a separate, explicitly approved identity for destructive retention or prune maintenance; the writer cannot delete backup snapshots or packs.
- Verify allowed write, read, and prefix-list operations as the writer, plus denied deletion outside `locks/`, before runner adoption.
