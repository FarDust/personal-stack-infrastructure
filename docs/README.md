# Documentation index

## Storage and access

- [ADR: dedicated federated Python reader](adr/python_federated_reader_adr.md): private workspace inputs, repository-only reader access, and live acceptance gates. Implemented in `python_federated_reader.tf`; tested in `tests/python_federated_reader.tftest.hcl`.
- [ADR: impersonated Python registry token reader](adr/python_registry_token_reader_adr.md): keyless reader account that a named minter impersonates for short-lived tokens. Implemented in `python_registry_token_reader.tf`; tested in `tests/python_registry_token_reader.tftest.hcl`.

- [ADR: panel backup identity](adr/panel_backup_identity_adr.md): dedicated managed-folder identity and HMAC custody boundary.

- [Shared artifacts](shared-artifacts.md): bucket, federation, registry, cost and delivery workflow.
- [Workspace backup storage](workspace-backup-storage.md): managed-folder backup writer.
- [ADR: isolated backup writers](adr/isolated_backup_writer_adr.md): one identity per folder for hosts that must not reach other backups. Implemented in `configs/workspace-backup-storage`, tested in `tests/isolated_backup_writer.tftest.hcl`.
- [Personal Wallet signing](wallet-signing.md): optional keyless pass signing and issuer setup.
- [ADR: Wallet signing](adr/wallet_signing_adr.md): dedicated identity, signing-only permission and verification boundary.
- [ADR: Loki prefix-scoped identity](adr/loki_gcs_prefix_identity_adr.md): service account, managed folder, credential type and lifecycle for Loki. Implemented in `configs/loki-storage`, `configs/storage` (`noncurrent_version_expiry`), tested in `tests/loki_storage.tftest.hcl`.
- [ADR: private asset CDN on the tailnet](adr/asset_connector_adr.md): free-tier private bucket plus IPv6-only caching connector, multi-tenant contract, cost guards. Implemented in `configs/asset-connector`, tested in `tests/asset_connector.tftest.hcl`.
- [ADR: operator access to the asset connector](adr/asset_connector_overseer_access_adr.md): key-only `overseer` account, passwordless sudo and the source-address restriction. Implemented in `configs/asset-connector/startup.sh`, tested in `tests/asset_connector.tftest.hcl`.
- [Operator access tool](../tools/node-operator-access/pyproject.toml): `node-operator-access render|apply`, the runbook of ADR part 2 for nodes that are not in Terraform; tests in `tools/node-operator-access/tests`.
- [ADR: dedicated GitHub image-publisher federation](adr/image-publisher-federation.md): publisher-only provider and phased removal of the general-provider member. Implemented in `publisher_federation.tf` and `configs/github-image-publisher`; tested in `publisher_federation.tftest.hcl`.
