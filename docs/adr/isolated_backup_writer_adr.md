# ADR: isolated backup writers

## Context

The workspace-backup writer can read and add objects in every workspace backup folder. Its key lives on one trusted control host. A roaming host that uploads its own backups needs a credential on that host. With the shared key, anyone who takes over the host could read and add objects in all the other backup folders. Restic encrypts the contents, but object names, sizes and the ability to add objects would still be exposed.

## Decision

- `isolated_backup_writers` maps an alias to one service account and one managed folder under `backups/workspaces/`.
- Each identity receives `roles/storage.objectViewer` and `roles/storage.objectCreator` on its own folder, and the existing lock-deleter custom role restricted to that folder's `locks/` prefix.
- Input validation rejects a folder shared with another writer, an account ID used by another identity in this configuration, and an alias too long for the IAM condition title.
- Aliases, account IDs and paths are sensitive Terraform Cloud input, but plans show them, as for the shared writer's folders. The default is empty and creates nothing.
- Terraform creates no key. Key custody stays outside state, as for the shared writer.

## Alternatives

- Reuse the shared writer key: no new resources, but one lost host exposes every folder. Rejected.
- Relay uploads through a trusted host: keeps cloud keys off the roaming host, but a backup then needs both hosts online. Rejected for unattended uploads.
- Short-lived tokens: a long unattended upload would need a renewal service on the host, which holds an equally powerful credential. Rejected.

## Consequences

- Every isolated writer adds one service account, one folder, two folder grants and one conditional project binding. None has a recurring charge.
- The writer cannot delete snapshots or packs. Retention needs a separate identity.
- Revoke a lost host by deleting its key; other backups are unaffected.
- Service-account keys use RSA signatures for authentication. Google offers no post-quantum key type for them; Restic encrypts the data with AES-256 before upload.

## Verification

- `tests/isolated_backup_writer.tftest.hcl` covers scope, defaults and each rejected input.
- After apply: create, read and list succeed in the own folder; reads in another backup folder and deletes outside `locks/` are denied. Then a real `restic init`, `backup` and `check` succeed as the isolated identity.
