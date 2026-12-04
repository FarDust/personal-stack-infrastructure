variable "mobile_push" {
  description = "Optional isolated, unbilled mobile push project and exact Android registration. Deployment identifiers and explicit sender principals are supplied privately by the owning workspace. Null provisions nothing."
  type = object({
    project_id       = string
    project_name     = string
    android_package  = string
    app_display_name = string
    senders          = map(string)
  })
  default   = null
  nullable  = true
  sensitive = true

  validation {
    condition = var.mobile_push == null ? true : (
      can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.mobile_push.project_id)) &&
      can(regex("^[A-Za-z0-9 '!-]{4,30}$", var.mobile_push.project_name)) &&
      can(regex("^[A-Za-z][A-Za-z0-9_]*(\\.[A-Za-z][A-Za-z0-9_]*){2,}$", var.mobile_push.android_package)) &&
      length(var.mobile_push.app_display_name) > 0 &&
      length(var.mobile_push.senders) > 0 &&
      alltrue([for alias, member in var.mobile_push.senders :
        can(regex("^[a-z][a-z0-9_]*$", alias)) &&
        can(regex("^(user|serviceAccount):[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", member))
      ])
    )
    error_message = "Provide a dedicated project, exact Android package and at least one aliased explicit user or service-account sender; group, domain and public grants are excluded."
  }

  validation {
    condition     = var.mobile_push == null ? true : var.mobile_push.project_id != var.project_id
    error_message = "Push registration must use a dedicated project rather than irreversibly attaching Firebase to the shared project."
  }
}

module "mobile_push" {
  count  = nonsensitive(var.mobile_push == null ? 0 : 1)
  source = "./configs/mobile-push"

  providers = {
    google      = google.bootstrap
    google-beta = google-beta
  }

  project_id       = var.mobile_push.project_id
  project_name     = var.mobile_push.project_name
  android_package  = var.mobile_push.android_package
  app_display_name = var.mobile_push.app_display_name
  senders          = var.mobile_push.senders
}

output "mobile_push_android_app_id" {
  description = "Registered Android app ID; output availability does not establish device receipt."
  value       = var.mobile_push == null ? null : module.mobile_push[0].android_app_id
  sensitive   = true
}

output "mobile_push_android_config_base64" {
  description = "Firebase's public Android configuration, retained privately because it contains deployment identifiers. Decode directly into the Android build input outside version control."
  value       = var.mobile_push == null ? null : module.mobile_push[0].android_config_base64
  sensitive   = true
}
