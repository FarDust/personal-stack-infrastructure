variable "project_id" {
  type      = string
  sensitive = true
  nullable  = false
}

variable "node_volume_identities" {
  type = map(object({
    service_account_id = string
  }))
  default   = {}
  sensitive = true
  nullable  = false

  validation {
    condition = (
      alltrue([for alias in keys(var.node_volume_identities) : can(regex("^[a-z][a-z0-9_-]{0,39}$", alias))]) &&
      alltrue([for item in values(var.node_volume_identities) : can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", item.service_account_id))])
    )
    error_message = "Use a lowercase alias and a valid 6-30 character service-account ID."
  }

  validation {
    condition     = length(distinct([for item in values(var.node_volume_identities) : item.service_account_id])) == length(var.node_volume_identities)
    error_message = "Every node needs its own service-account ID."
  }
}
