output "artifact_bucket_name" {
  description = "The shared private artifact bucket for agent and cluster workloads."
  sensitive   = true
  value       = module.storage.artifact_bucket_name
}

output "dvc_base_url" {
  description = "Shared DVC namespace; append the repository's stable project slug."
  value       = module.storage.dvc_base_url
  sensitive   = true
}

output "workspace_backup_writer_service_account" {
  description = "The service-account principal used by the externally managed workspace-backup runner."
  value       = module.workspace_backup_storage.writer_service_account_email
  sensitive   = true
}

output "workspace_backup_managed_folder_paths" {
  description = "The private managed-folder paths reserved for workspace backups."
  value       = module.workspace_backup_storage.managed_folder_paths
  sensitive   = true
}

output "isolated_backup_writer_service_accounts" {
  description = "Isolated backup-writer principals keyed by alias."
  value       = module.workspace_backup_storage.isolated_writer_service_account_emails
  sensitive   = true
}

output "cluster_artifact_registry_repository_url" {
  description = "Private Docker registry URL for internal cluster images."
  value       = module.cluster_artifact_registry.cluster_artifact_registry_repository_url
  sensitive   = true
}

output "python_artifact_registry_repository_url" {
  description = "Private Python simple-index URL (Artifact Registry) for internal packages; authenticate with an OAuth token, never a static key."
  value       = "https://${var.python_artifact_registry_location}-python.pkg.dev/${var.project_id}/${var.python_artifact_registry_repository_id}/simple/"
  sensitive   = true
}

data "google_iam_workload_identity_pool_provider" "github" {
  project                            = var.project_id
  workload_identity_pool_id          = "github-${var.identity_pool_id}"
  workload_identity_pool_provider_id = "github-${var.identity_provider_id}"

  depends_on = [module.github-identity-federation]
}

output "github_workload_identity_provider" {
  description = "Full resource name of the GitHub workload identity provider, for the workflow `workload_identity_provider` input. Record it privately."
  value       = data.google_iam_workload_identity_pool_provider.github.name
  sensitive   = true
}

output "github_image_publisher_workload_identity_provider" {
  description = "Full publisher-specific provider name for the image publication workflow. Record it privately."
  value       = module.github_image_publisher.provider_name
  sensitive   = true

  precondition {
    condition = contains(keys(var.federated_github_users), var.github_image_publisher.federated_user_key) ? (
      length(var.federated_github_users[var.github_image_publisher.federated_user_key].allowed-repositories) == 1 &&
      var.federated_github_users[var.github_image_publisher.federated_user_key].allowed-repositories[0] == var.github_image_publisher.repository
    ) : false
    error_message = "The image publisher key must identify one federated user whose sole allowed repository exactly matches the publisher repository."
  }

  precondition {
    condition     = var.github_image_publisher.workload_identity_provider_id != var.identity_provider_id
    error_message = "The image publisher must use a provider ID distinct from the general GitHub provider ID."
  }

  precondition {
    condition     = local.github_image_publisher_principal == null ? false : contains(values(var.cluster_artifact_registry_writers), local.github_image_publisher_principal)
    error_message = "The selected image-publisher service account must have an Artifact Registry writer grant."
  }
}

output "federated_github_service_accounts" {
  description = "Federated service-account emails keyed by federated user alias, for the workflow `service_account` input. Record them privately."
  value       = { for alias, user in module.github-identity-federation.federated-github-users : alias => user.federated-user.email }
  sensitive   = true
}

output "loki_storage_service_account" {
  description = "The service-account principal that stores Loki data under its managed folder."
  value       = module.loki_storage.service_account_email
  sensitive   = true
}

output "loki_storage_managed_folder_path" {
  description = "The managed folder that scopes the Loki identity."
  value       = module.loki_storage.managed_folder_path
  sensitive   = true
}
output "wallet_signer_service_account_email" {
  description = "Dedicated Wallet issuer Developer identity; no private key is created."
  value       = module.wallet_signing.signer_service_account_email
  sensitive   = true
}

output "asset_connector_bucket_name" {
  description = "The private asset bucket behind the tailnet connector."
  value       = module.asset_connector.bucket_name
  sensitive   = true
}

output "asset_connector_service_account" {
  description = "The connector VM identity (object read on the asset bucket only)."
  value       = module.asset_connector.service_account_email
  sensitive   = true
}

output "asset_connector_service_account_unique_id" {
  description = "Subject claim of the tailnet federated identity (the connector VM identity)."
  value       = module.asset_connector.service_account_unique_id
  sensitive   = true
}
