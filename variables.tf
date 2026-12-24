variable "github_repository_owner" {
  type        = string
  description = "GitHub repository owner permitted to authenticate; supplied by Terraform Cloud."
  sensitive   = true
  nullable    = false
}

variable "gcp_region" {
  type        = string
  description = "The region in which the resources will be provisioned."
  default     = "us-central1"
  sensitive   = false
}

variable "project_id" {
  type        = string
  description = "The ID of the project in which the resources will be provisioned."
  sensitive   = true
}

variable "identity_pool_id" {
  type        = string
  description = "The ID of the Identity pool."
  sensitive   = true
}

variable "identity_provider_id" {
  type        = string
  description = "The ID of the Identity pool provider."
  sensitive   = true
}

variable "federated_github_users" {
  type = map(object({
    name                 = string
    display_name         = string
    description          = string
    allowed-repositories = list(string)
  }))
  description = "The Github users to federate."
  sensitive   = false
}

variable "artifact_bucket_name" {
  type        = string
  description = "The shared private artifact bucket name supplied by Terraform Cloud."
  sensitive   = true
}

variable "artifact_bucket_location" {
  type        = string
  description = "Shared artifact bucket location supplied by Terraform Cloud."
  sensitive   = true
  nullable    = false

  validation {
    condition     = can(regex("^[a-z]+-[a-z]+[0-9]+$", lower(var.artifact_bucket_location)))
    error_message = "Provide a regional location identifier and review its cost before deployment."
  }
}

variable "artifact_bucket_writers" {
  type        = map(string)
  description = "Non-secret role aliases mapped to approved IAM user, group or service-account principals. Values are supplied by Terraform Cloud."
  sensitive   = true
  nullable    = false
}

variable "workspace_backup_folder_paths" {
  type        = map(string)
  description = "Sensitive aliases mapped to one to twenty distinct private workspace backup folder paths, supplied by Terraform Cloud."
  default     = {}
  sensitive   = true
  nullable    = false

  validation {
    condition = length(var.workspace_backup_folder_paths) == 0 || (
      length(var.workspace_backup_folder_paths) <= 20 &&
      length(toset(values(var.workspace_backup_folder_paths))) == length(var.workspace_backup_folder_paths) &&
      alltrue([
        for path in values(var.workspace_backup_folder_paths) :
        can(regex("^backups/workspaces/[a-z0-9][a-z0-9-]*/$", path))
      ])
    )
    error_message = "Configure one to twenty distinct lowercase workspace backup paths under backups/workspaces/, each with a trailing slash."
  }
}

variable "panel_backup_bucket_name" {
  type        = string
  description = "Private bucket holding panel backups, supplied by Terraform Cloud."
  default     = ""
  sensitive   = true
  nullable    = false

  validation {
    condition     = var.panel_backup_folder_path == "" || length(var.panel_backup_bucket_name) >= 3
    error_message = "A bucket name is required when panel backups are enabled."
  }
}

variable "panel_backup_folder_path" {
  type        = string
  description = "Server UUID and trailing slash identifying the managed backup folder; empty disables it."
  default     = ""
  sensitive   = true
  nullable    = false

  validation {
    condition     = var.panel_backup_folder_path == "" || can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/$", var.panel_backup_folder_path))
    error_message = "Use an empty value or one lowercase server UUID followed by a slash."
  }
}

variable "panel_backup_grant_enabled" {
  type        = bool
  description = "Grant folder access and enable the backup service account. Set false to revoke access while retaining the managed folder."
  default     = true
  nullable    = false
}

variable "workspace_backup_writer_service_account_id" {
  type        = string
  description = "The generic account ID for the workspace-backup writer identity."
  default     = "workspace-backup-writer"
  nullable    = false

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.workspace_backup_writer_service_account_id))
    error_message = "Use a 6-30 character lowercase service-account ID with letters, numbers, and hyphens."
  }
}

variable "isolated_backup_writers" {
  type = map(object({
    service_account_id = string
    folder_path        = string
  }))
  description = "Sensitive aliases mapped to one dedicated writer identity and the single managed backup folder it may use, supplied by Terraform Cloud."
  default     = {}
  sensitive   = true
  nullable    = false

  validation {
    condition = (
      alltrue([for alias in keys(var.isolated_backup_writers) : can(regex("^[a-z][a-z0-9_-]{0,39}$", alias))]) &&
      alltrue([for writer in values(var.isolated_backup_writers) : can(regex("^backups/workspaces/[a-z0-9][a-z0-9-]*/$", writer.folder_path))]) &&
      alltrue([for writer in values(var.isolated_backup_writers) : can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", writer.service_account_id))])
    )
    error_message = "Each isolated writer needs an alias of at most 40 lowercase characters, a lowercase path under backups/workspaces/ with a trailing slash and a valid 6-30 character service-account ID."
  }

  validation {
    condition = (
      length(distinct([for writer in values(var.isolated_backup_writers) : writer.folder_path])) == length(var.isolated_backup_writers) &&
      length(distinct([for writer in values(var.isolated_backup_writers) : writer.service_account_id])) == length(var.isolated_backup_writers) &&
      length(setintersection([for writer in values(var.isolated_backup_writers) : writer.folder_path], values(var.workspace_backup_folder_paths))) == 0 &&
      !contains([for writer in values(var.isolated_backup_writers) : writer.service_account_id], var.workspace_backup_writer_service_account_id)
    )
    error_message = "Isolated writers must not share a folder or an identity with each other or with the workspace backup writer."
  }

  validation {
    condition     = length(var.isolated_backup_writers) == 0 || length(var.workspace_backup_folder_paths) > 0
    error_message = "Isolated writers reuse the lock-deleter role, which exists only when workspace backup folders are configured."
  }

  validation {
    condition = alltrue([
      for writer in values(var.isolated_backup_writers) : !startswith(writer.service_account_id, "asset-") && !contains(concat(
        ["panel-backup-writer", var.loki_service_account_id, var.wallet_signer_service_account_id],
        [for reader in values(var.python_registry_token_readers) : reader.account_id],
      ), writer.service_account_id)
    ])
    error_message = "An isolated writer must not reuse the account ID of another identity in this configuration."
  }
}

variable "cluster_artifact_registry_location" {
  type        = string
  description = "Artifact Registry location for private cluster Docker images, supplied by Terraform Cloud."
  sensitive   = false
  nullable    = false

  validation {
    condition     = can(regex("^[a-z]+-[a-z]+[0-9]+$", lower(var.cluster_artifact_registry_location)))
    error_message = "Provide a regional Artifact Registry location and review its cost before deployment."
  }
}

variable "cluster_artifact_registry_repository_id" {
  type        = string
  description = "Artifact Registry repository ID for private cluster Docker images."
  sensitive   = false
  nullable    = false

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,62}$", var.cluster_artifact_registry_repository_id))
    error_message = "The repository ID must be 3-63 lowercase letters, numbers, or hyphens and start with a letter."
  }
}

variable "cluster_artifact_registry_writers" {
  type        = map(string)
  description = "Non-secret aliases mapped to approved Artifact Registry writer principals. Values are supplied by Terraform Cloud."
  default     = {}
  sensitive   = true
  nullable    = false

  validation {
    condition     = alltrue([for principal in values(var.cluster_artifact_registry_writers) : can(regex("^(user|serviceAccount|group):[^\\s]+@[^\\s]+$", principal))])
    error_message = "Use explicit user, group or service-account email principals; public grants are not allowed."
  }
}

variable "cluster_artifact_registry_readers" {
  type        = map(string)
  description = "Non-secret aliases mapped to approved Artifact Registry reader principals. Values are supplied by Terraform Cloud."
  default     = {}
  sensitive   = true
  nullable    = false

  validation {
    condition     = alltrue([for principal in values(var.cluster_artifact_registry_readers) : can(regex("^(user|serviceAccount|group):[^\\s]+@[^\\s]+$", principal))])
    error_message = "Use explicit user, group or service-account email principals; public grants are not allowed."
  }
}

variable "python_artifact_registry_location" {
  type        = string
  description = "Artifact Registry location for the private internal Python repository, supplied by Terraform Cloud."
  sensitive   = true
  nullable    = false

  validation {
    condition     = can(regex("^[a-z]+-[a-z]+[0-9]+$", lower(var.python_artifact_registry_location)))
    error_message = "Provide a regional Artifact Registry location and review its cost before deployment."
  }
}

variable "python_artifact_registry_repository_id" {
  type        = string
  description = "Artifact Registry repository ID for the private internal Python repository."
  sensitive   = true
  nullable    = false

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,62}$", var.python_artifact_registry_repository_id))
    error_message = "The repository ID must be 3-63 lowercase letters, numbers, or hyphens and start with a letter."
  }
}

variable "python_artifact_registry_writers" {
  type        = map(string)
  description = "Non-secret aliases mapped to approved Artifact Registry writer principals. Values are supplied by Terraform Cloud."
  default     = {}
  sensitive   = true
  nullable    = false

  validation {
    condition     = alltrue([for principal in values(var.python_artifact_registry_writers) : can(regex("^(user|serviceAccount|group):[^\\s]+@[^\\s]+$", principal))])
    error_message = "Use explicit user, group or service-account email principals; public grants are not allowed."
  }
}

variable "python_artifact_registry_readers" {
  type        = map(string)
  description = "Non-secret aliases mapped to approved Artifact Registry reader principals. Values are supplied by Terraform Cloud."
  default     = {}
  sensitive   = true
  nullable    = false

  validation {
    condition     = alltrue([for principal in values(var.python_artifact_registry_readers) : can(regex("^(user|serviceAccount|group):[^\\s]+@[^\\s]+$", principal))])
    error_message = "Use explicit user, group or service-account email principals; public grants are not allowed."
  }
}

variable "loki_storage_folder_path" {
  type        = string
  description = "The managed folder that scopes the Loki object-storage identity. Empty disables it."
  default     = "loki/cluster/"
  nullable    = false

  validation {
    condition     = var.loki_storage_folder_path == "" || can(regex("^loki/[a-z0-9][a-z0-9-]*/$", var.loki_storage_folder_path))
    error_message = "Use an empty value or a lowercase path directly under loki/ with a trailing slash, for example loki/cluster/."
  }
}

variable "loki_service_account_id" {
  type        = string
  description = "The generic account ID for the Loki object-storage identity."
  default     = "loki-cluster-storage"
  nullable    = false

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.loki_service_account_id))
    error_message = "Use a 6-30 character lowercase service-account ID with letters, numbers, and hyphens."
  }
}

variable "loki_noncurrent_version_days" {
  type        = number
  description = "Days after which noncurrent object versions under the Loki folder are deleted."
  default     = 3
  nullable    = false

  validation {
    condition     = var.loki_noncurrent_version_days >= 1 && var.loki_noncurrent_version_days == floor(var.loki_noncurrent_version_days)
    error_message = "Use a whole number of days, at least 1."
  }
}
variable "wallet_signer_service_account_id" {
  description = "Dedicated Wallet pass signing service-account identifier from workspace configuration."
  type        = string
  sensitive   = true
  default     = ""

  validation {
    condition     = length(var.wallet_signer_members) == 0 || can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.wallet_signer_service_account_id))
    error_message = "Wallet signing requires a valid dedicated service-account identifier."
  }
}

variable "wallet_signer_members" {
  description = "Explicit principals allowed to sign personal Wallet passes. Empty disables the module."
  type        = list(string)
  sensitive   = true
  default     = []

  validation {
    condition     = length(distinct(var.wallet_signer_members)) == length(var.wallet_signer_members) && alltrue([for member in var.wallet_signer_members : can(regex("^(user|serviceAccount):[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", member))])
    error_message = "Wallet signers must be distinct explicit user or service-account email principals."
  }
}

variable "asset_connector_region" {
  type        = string
  description = "Always Free region for the asset connector; supplied by Terraform Cloud."
  sensitive   = true
  nullable    = false
}

variable "asset_connector_zone" {
  type        = string
  description = "Zone for the asset connector VM; supplied by Terraform Cloud."
  sensitive   = true
  nullable    = false
}

variable "asset_connector_bucket_name" {
  type        = string
  description = "Private asset bucket name; supplied by Terraform Cloud."
  sensitive   = true
  nullable    = false
}

variable "asset_connector_cors_origin" {
  type        = string
  description = "The single HTTPS origin allowed to read assets; supplied by Terraform Cloud."
  sensitive   = true
  nullable    = false
}

variable "asset_connector_tailscale_tag" {
  type        = string
  description = "Tailscale ACL tag the connector advertises."
  default     = "tag:asset-connector"
  nullable    = false
}

variable "asset_connector_tailscale_version" {
  type        = string
  description = "Pinned Tailscale static release staged in the asset bucket."
  nullable    = false
}

variable "asset_connector_tailscale_sha256" {
  type        = string
  description = "SHA-256 of the pinned Tailscale tarball."
  nullable    = false
}

variable "asset_connector_caddy_version" {
  type        = string
  description = "Pinned Caddy release staged in the asset bucket."
  nullable    = false
}

variable "asset_connector_caddy_sha512" {
  type        = string
  description = "SHA-512 of the pinned Caddy tarball."
  nullable    = false
}

variable "asset_connector_rclone_version" {
  type        = string
  description = "Pinned rclone release staged in the asset bucket."
  nullable    = false
}

variable "asset_connector_rclone_sha256" {
  type        = string
  description = "SHA-256 of the pinned rclone package."
  nullable    = false
}

variable "asset_connector_tenants" {
  type = map(object({
    writers = list(string)
  }))
  description = "CDN project prefixes with extra writer principals; supplied by Terraform Cloud."
  sensitive   = true
  nullable    = false
}

variable "asset_connector_notification_email" {
  type        = string
  description = "Recipient of the egress alert; null leaves it without a channel."
  default     = null
  sensitive   = true
}

variable "asset_connector_billing_account_id" {
  type        = string
  description = "Billing account for the connector budget alert; null skips the budget."
  default     = null
  sensitive   = true
}

variable "asset_connector_budget_usd" {
  type        = number
  description = "Monthly budget alert for resources labelled as the connector."
  default     = 5
  nullable    = false
}

variable "asset_connector_tailscale_client_id" {
  type        = string
  description = "Client id of the Tailscale federated identity trusting the connector VM identity; supplied by Terraform Cloud."
  sensitive   = true
  nullable    = false
}

variable "asset_connector_overseer_public_key" {
  type        = string
  description = "Public ed25519 key of the connector operator account; supplied by Terraform Cloud. Null skips the account."
  default     = null
  sensitive   = true
}

variable "asset_connector_overseer_source_ip" {
  type        = string
  description = "Tailnet address allowed to log in as the connector operator account; supplied by Terraform Cloud."
  default     = null
  sensitive   = true
}

variable "node_volume_identities" {
  type = map(object({
    service_account_id  = string
    bucket_name         = string
    folder_path         = string
    public_certificates = map(string)
  }))
  description = "Aliases mapped to one node identity, the single managed folder it may use, and the certificates of the keys that the node created. Supplied by Terraform Cloud; rules in configs/node-volume-storage."
  default     = {}
  sensitive   = true
  nullable    = false

  validation {
    condition = alltrue([for item in values(var.node_volume_identities) :
      !contains([var.artifact_bucket_name, var.panel_backup_bucket_name, var.asset_connector_bucket_name], item.bucket_name)
    ])
    error_message = "Node volumes cannot use the artifact, panel backup or asset buckets."
  }
}
