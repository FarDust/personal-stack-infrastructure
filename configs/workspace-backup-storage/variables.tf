variable "project_id" {
  type        = string
  description = "The project that owns the shared backup bucket."
  sensitive   = true
  nullable    = false
}

variable "artifact_bucket_name" {
  type        = string
  description = "The shared bucket that contains managed workspace backup folders."
  sensitive   = true
  nullable    = false
}

variable "workspace_backup_folder_paths" {
  type        = map(string)
  description = "Sensitive aliases mapped to one to twenty distinct managed workspace backup folder paths."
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

variable "writer_service_account_id" {
  type        = string
  description = "The generic account ID for the managed workspace-backup writer identity."
  default     = "workspace-backup-writer"
  nullable    = false

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.writer_service_account_id))
    error_message = "Use a 6-30 character lowercase service-account ID with letters, numbers, and hyphens."
  }
}

variable "isolated_backup_writers" {
  type = map(object({
    service_account_id = string
    folder_path        = string
  }))
  description = "Sensitive aliases mapped to one dedicated writer identity and the single managed backup folder it may use."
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
      !contains([for writer in values(var.isolated_backup_writers) : writer.service_account_id], var.writer_service_account_id)
    )
    error_message = "Isolated writers must not share a folder or an identity with each other or with the workspace backup writer."
  }

  validation {
    condition     = length(var.isolated_backup_writers) == 0 || length(var.workspace_backup_folder_paths) > 0
    error_message = "Isolated writers reuse the lock-deleter role, which exists only when workspace backup folders are configured."
  }
}
