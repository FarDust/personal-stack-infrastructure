# Node volume identities

Status: accepted, 2026-12-24. The first version, in which Terraform also created the folder, the grant and the key, was replaced the same day.

## Context

Cluster nodes mount bucket folders through a volume plugin. An identity that covers a whole bucket is more than one node needs. A node that is easier to reach or to lose than the others should hold a key for its own data only.

The first apply created the account and failed on the rest. The Terraform identity may not create managed folders in that bucket (`storage.managedFolders.create`) or upload keys (`iam.serviceAccountKeys.create`).

## Decision

- Terraform creates one service account per node, in `configs/node-volume-storage`. The account has no access by itself.
- The owner of the project creates the managed folder, its one grant and the key upload by hand, with the commands below. The Terraform identity gets no new rights.
- The node creates its own RSA key pair. Only the certificate leaves the node. The private key is not in Terraform state, in a variable or on another machine.
- The grant is `roles/storage.objectUser` on the managed folder. That role lists, reads, writes and deletes objects and nested folders, and cannot change access rules.
- Every node has its own account and its own folder, at least two levels deep, and never a folder inside the folder of another node. The folder holds only data of services that may run on that node, and is never in the artifact, panel backup or asset buckets. The owner checks these rules before the grant; no code enforces them.

## Commands

On the node, as root. The certificate is valid for two years:

```bash
umask 077
openssl req -x509 -newkey rsa:2048 -nodes -keyout key.pem -out cert.pem -days 730 -subj /CN=node-volume
```

As the owner of the project, with a copy of `cert.pem` only. The bucket needs uniform bucket-level access:

```bash
gcloud storage managed-folders create gs://BUCKET/SERVICE/DATA/ --project=PROJECT
gcloud storage managed-folders add-iam-policy-binding gs://BUCKET/SERVICE/DATA/ \
  --member=serviceAccount:ACCOUNT@PROJECT.iam.gserviceaccount.com --role=roles/storage.objectUser --project=PROJECT
gcloud iam service-accounts keys upload cert.pem --iam-account=ACCOUNT@PROJECT.iam.gserviceaccount.com --project=PROJECT
```

Then build the service-account file on the node from `key.pem`, the account address and the key ID that the last command prints. Remove `key.pem` when the file works.

## Alternatives

- **More rights for the Terraform identity** through `bootstrap/storage`: everything would be in code, but a shared identity would gain power over a bucket with the data of many services.
- **An IAM condition on the object name:** listing is checked against the bucket, so an object-name condition does not limit it. A managed folder does.
- **A key created by Terraform or by Google:** the private key would be in the state or would have to be sent to the node.
- **Keyless federation:** the volume plugin reads a service-account file, and the nodes have no identity provider of their own yet. Reconsider when they do.
- **A post-quantum key:** Google accepts RSA keys for service accounts. No post-quantum option exists here.

## Consequences

- A stolen key can still read, change, delete and fill its own folder. It reaches nothing else.
- Terraform does not see changes to the folder, the grant or the key. Check them with `gcloud storage managed-folders get-iam-policy` and `gcloud iam service-accounts keys list`.
- **Removing an entry** deletes the account, and its key and access with it. The folder and its data stay.
- **Renaming an alias** makes Terraform replace the account, which breaks the grant and the key. Use a state move, or keep the alias.
- **Emergency:** disable the service account. An access token that was already issued can work for up to an hour.
- **Replacing a key:** upload a second certificate, change the file on the node, then delete the old key. The node keeps access all the time.
- **Expiry:** the key ends with its certificate, and nothing warns about it. Record the date with the documentation of the node.

## Verification

`tests/node_volume_storage.tftest.hcl` covers the account, the empty default and the rejected inputs. On 2026-12-24 the first node listed, wrote, read and deleted in its own folder through a mounted volume. The bucket root, the parent folder, another folder, a write outside the folder and the access rules were refused with 403.
