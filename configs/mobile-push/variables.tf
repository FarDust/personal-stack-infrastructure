variable "project_id" {
  description = "Dedicated, previously unprovisioned project identifier supplied privately."
  type        = string
  sensitive   = true
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "Provide a valid dedicated Google project identifier."
  }
}

variable "project_name" {
  description = "Private display name of the isolated notification project."
  type        = string
  sensitive   = true
  validation {
    condition     = can(regex("^[A-Za-z0-9 '!-]{4,30}$", var.project_name))
    error_message = "Project display name must contain 4-30 supported display-name characters."
  }
}

variable "android_package" {
  description = "Exact Android application ID, supplied by the owning workspace."
  type        = string
  sensitive   = true
  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9_]*(\\.[A-Za-z][A-Za-z0-9_]*){2,}$", var.android_package))
    error_message = "Provide an exact Android package with at least three components."
  }
}

variable "app_display_name" {
  description = "Private Android registration display name."
  type        = string
  sensitive   = true
  validation {
    condition     = length(trimspace(var.app_display_name)) > 0
    error_message = "Provide a non-empty Android registration display name."
  }
}

variable "senders" {
  description = "Neutral aliases mapped to explicit existing operator or service-account principals allowed to send messages. This module creates no credentials."
  type        = map(string)
  sensitive   = true
  validation {
    condition = length(var.senders) > 0 && alltrue([for alias, member in var.senders :
      can(regex("^[a-z][a-z0-9_]*$", alias)) &&
      can(regex("^(user|serviceAccount):[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", member))
    ])
    error_message = "Use aliased explicit user or serviceAccount senders rather than public, domain or group grants."
  }
}
