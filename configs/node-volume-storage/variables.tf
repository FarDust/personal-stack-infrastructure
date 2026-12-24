variable "project_id" {
  type      = string
  sensitive = true
  nullable  = false
}

variable "node_volume_identities" {
  type = map(object({
    service_account_id  = string
    bucket_name         = string
    folder_path         = string
    public_certificates = map(string)
  }))
  default   = {}
  sensitive = true
  nullable  = false

  validation {
    condition = (
      alltrue([for alias in keys(var.node_volume_identities) : can(regex("^[a-z][a-z0-9_-]{0,39}$", alias))]) &&
      alltrue([for item in values(var.node_volume_identities) : can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", item.service_account_id))]) &&
      alltrue([for item in values(var.node_volume_identities) : can(regex("^[a-z0-9][a-z0-9._-]{1,61}[a-z0-9]$", item.bucket_name))])
    )
    error_message = "Use a lowercase alias, a valid 6-30 character service-account ID and a valid bucket name."
  }

  validation {
    condition = alltrue([for item in values(var.node_volume_identities) :
      can(regex("^[A-Za-z0-9_-]+(/[A-Za-z0-9_-]+)+/$", item.folder_path))
    ])
    error_message = "folder_path needs at least two plain path segments and a trailing slash, so that it can never be a whole bucket or a top-level folder."
  }

  validation {
    condition = alltrue(flatten([for a, x in var.node_volume_identities : [for b, y in var.node_volume_identities :
      a == b || x.bucket_name != y.bucket_name || !startswith(x.folder_path, y.folder_path)
    ]]))
    error_message = "Two nodes cannot use the same folder or folders inside each other."
  }

  validation {
    condition = alltrue(flatten([for item in values(var.node_volume_identities) : [for name, pem in item.public_certificates :
      can(regex("^[a-z0-9-]{1,32}$", name)) && startswith(pem, "-----BEGIN CERTIFICATE-----") && !strcontains(pem, "PRIVATE KEY")
    ]]))
    error_message = "public_certificates maps a short lowercase name to a certificate, and must not contain a private key."
  }

  validation {
    condition     = length(distinct([for item in values(var.node_volume_identities) : item.service_account_id])) == length(var.node_volume_identities)
    error_message = "Every node needs its own service-account ID."
  }
}
