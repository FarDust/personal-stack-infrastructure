# Changelog

This repository's releases follow Semantic Versioning once tagged.

## [0.1.0] - 2026-12-03

### Added

- Optional isolated, unbilled Firebase Cloud Messaging project and exact Android registration, controlled by private workspace configuration.
- Additive message-creation-only sender permissions, protected resource lifecycle and regression tests for billing, package and principal boundaries.
- First-party beta provider lock for Firebase resources and GitGuardian plus always-on system Gitleaks pre-commit scanning.
- Explicit repository version manifest. Source release, reviewed infrastructure plan and live application acceptance remain separate receipts.
- The new project enables the IAM API before its custom sender role, and an empty Android display name is rejected.
- Project creation does not enable the Compute API, which needs billing, and Android application IDs with two components are accepted.

## [Unreleased]

### Added

- `configs/workspace-backup-storage` accepts one to twenty distinct managed workspace backup folders instead of exactly two (twenty is the IAM limit on conditional bindings of one role to one principal); each folder gets the same folder-scoped reader/creator grants and lock-prefix delete binding (backward-compatible MINOR capability).
- Impersonated Python registry token readers: keyless repository-scoped reader accounts that named service-account minters impersonate for short-lived tokens (backward-compatible MINOR capability; default disabled). ADR `docs/adr/python_registry_token_reader_adr.md`.
- `tools/node-operator-access`: idempotent `atelo`/`overseer` operator-account bootstrap with sshd simulation, backup and rollback for nodes outside Terraform. `apply` takes `--overseer-public-key-file` and `--overseer-private-key-file` (the overseer key pair; the sudo account's key comes from the ssh alias), reverts through the CLI when the post-apply `overseer` login fails, and `revert --backup-dir` removes an `overseer` account it created.

### Fixed

- `tools/node-operator-access` backs up files without `cp -a --parents`, which fails on absolute paths with coreutils 9.1 (Debian 12; first seen on the asset connector 2026-11-19, reverted cleanly). The overseer source address is validated as 100.64.0.0/10 without leading zeros in Terraform, the boot script and the tool.
- `sshd -T` checks in `tools/node-operator-access` and the asset connector startup script capture the output before `grep`: under `set -o pipefail` an early-exiting `grep -q` made `sshd` die of SIGPIPE (exit 141), so every check failed and the drop-in was always rolled back (first seen on an Oracle micro node, 2026-11-19, reverted cleanly).

- `configs/asset-connector`: optional key-only `overseer` operator account with passwordless sudo, restricted by sshd to one tailnet source address (backward-compatible MINOR capability; default disabled). ADR `docs/adr/asset_connector_overseer_access_adr.md`.

- Dedicated federated Python repository readers selected by neutral account aliases (backward-compatible MINOR capability; default disabled).

- Prefix-scoped expiry of noncurrent panel backup versions in the shared bucket, preserving other prefixes and soft deletion.

- Optional dedicated panel backup identity scoped to one managed folder, without storing HMAC secrets in Terraform state.

- `configs/loki-storage`: dedicated Loki service account with `roles/storage.objectAdmin` on the managed folder `loki/cluster/` only.
- `noncurrent_version_expiry` input of `configs/storage`: prefix-scoped deletion of noncurrent versions, applied to `loki/cluster/` after 3 days.
- ADR `docs/adr/loki_gcs_prefix_identity_adr.md` and documentation index.
