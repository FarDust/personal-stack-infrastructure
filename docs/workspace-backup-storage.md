# Workspace Backup Storage

`configs/workspace-backup-storage` creates a dedicated writer identity and one protected Cloud Storage managed folder per configured path. Folder paths are sensitive Terraform Cloud input, not repository configuration.

## Contract

- `workspace_backup_folder_paths` maps aliases to one to twenty distinct paths under `backups/workspaces/`, each with a trailing slash. Twenty is the IAM limit on conditional bindings of one role to one principal, and every folder adds one lock-delete binding.
- Resource addresses are keyed by alias. Add a folder by adding an entry and keeping every existing alias and path unchanged; the plan must show only additions.
- Renaming or removing an alias plans a destroy. `PREVENT` stops the managed-folder delete only when the apply runs, after its IAM grants may already be removed, so reject any plan that destroys or replaces a workspace backup resource. Removing a folder needs a deliberate state operation, and an empty map disables the module only before its first apply.
- The writer receives `roles/storage.objectViewer` and `roles/storage.objectCreator` on each managed folder.
- A project custom role grants only `storage.objects.delete`; conditional project bindings restrict it to each folder's `locks/` prefix.
- The module never creates a service-account key. Key custody and runner configuration remain external to Terraform state.
- `isolated_backup_writers` adds a separate identity limited to one folder, for hosts that must not reach the other backups. See [ADR: isolated backup writers](adr/isolated_backup_writer_adr.md).

## Operating Gates

- Verify an actual restore before scheduling backups.
- Use a separate, explicitly approved identity for destructive retention or prune maintenance; the writer cannot delete backup snapshots or packs.
- Verify allowed write, read, and prefix-list operations as the writer, plus denied deletion outside `locks/`, before runner adoption.
