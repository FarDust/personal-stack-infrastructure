# Node volume identities

Status: accepted, 2026-12-24.

## Context

Cluster nodes mount bucket folders through a volume plugin. An identity that covers a whole bucket is more than one node needs. A node that is easier to reach or to lose than the others should hold a key for its own data only.

## Decision

- Each such node gets its own service account in `configs/node-volume-storage`, with `roles/storage.objectUser` on one managed folder. That role lists, reads, writes and deletes objects and nested folders, and cannot change access rules.
- The node creates its own RSA key pair. Only the certificate goes to Terraform, which uploads it as the public key of the account. The private key is not in Terraform state, in a variable or on another machine.
- The folder path needs at least two segments, so an input mistake cannot grant a whole bucket or a top-level folder.
- Two nodes cannot have the same folder or nested folders, and the artifact, panel backup and asset buckets are refused.
- Existing identities stay as they are.

## Alternatives

- **An IAM condition on the object name:** listing is checked against the bucket, so an object-name condition does not limit it. A managed folder does.
- **A key created by Terraform:** the private key would be stored in the state.
- **Keyless federation:** the volume plugin reads a service-account file, and the nodes have no identity provider of their own yet. Reconsider when they do.
- **A post-quantum key:** Google accepts RSA keys for service accounts. No post-quantum option exists here.

## Consequences

- A stolen key can still read, change, delete and fill its own folder. It reaches nothing else.
- **Removing an entry** deletes the account, its keys and its grant, and leaves the folder and its data in the bucket (`deletion_policy = "ABANDON"`). To use the folder again, import it first.
- **Renaming an alias** makes Terraform create the same account and folder again, which fails. Use a state move, or keep the alias.
- **Emergency:** disable the service account, then remove the entry. An access token that was already issued can work for up to an hour.
- **Replacing a certificate:** add the new one under a second name and apply, change the key on the node, then remove the old name and apply. The node keeps access all the time.
- **Expiry:** the key follows the end date of its certificate, and Terraform does not warn about it. Record the date with the node's documentation.
- If the bucket keeps old versions, overwritten objects add storage cost until a lifecycle rule removes them.

## Verification

`tests/node_volume_storage.tftest.hcl` and `tests/node_volume_storage_root.tftest.hcl` cover the single grant and its owner, two overlapping certificates, the empty default and the rejected inputs. After an apply, test from the node that its own folder can be listed, written and mounted, and that the bucket root and another folder are refused.
