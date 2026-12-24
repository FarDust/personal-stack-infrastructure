# This isolated project has no billing association or paid product resources.
# Read docs/adr/mobile_push_project_adr.md in the root for the custody boundary.
resource "google_project" "push" {
  provider        = google
  project_id      = var.project_id
  name            = var.project_name
  deletion_policy = "PREVENT"

  # false would enable the Compute API to delete the default network, and that API needs billing.
  # With Compute off, no default network exists. docs/adr/mobile_push_project_adr.md
  auto_create_network = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_service" "firebase_management" {
  provider           = google
  project            = google_project.push.project_id
  service            = "firebase.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "service_usage" {
  provider           = google
  project            = google_project.push.project_id
  service            = "serviceusage.googleapis.com"
  disable_on_destroy = false
}

# The custom sender role is a resource of this project, so its IAM API must be on first.
resource "google_project_service" "iam" {
  provider           = google
  project            = google_project.push.project_id
  service            = "iam.googleapis.com"
  disable_on_destroy = false

  depends_on = [google_project_service.service_usage]
}

resource "google_firebase_project" "push" {
  provider = google-beta
  project  = google_project.push.project_id

  depends_on = [google_project_service.firebase_management, google_project_service.service_usage]

  lifecycle {
    prevent_destroy = true
  }
}

locals {
  runtime_services = toset([
    "fcm.googleapis.com",
    "firebaseinstallations.googleapis.com",
    "fcmregistrations.googleapis.com",
  ])
  sender_aliases = nonsensitive(toset(keys(var.senders)))
}

resource "google_project_service" "runtime" {
  provider           = google-beta
  for_each           = local.runtime_services
  project            = google_firebase_project.push.project
  service            = each.value
  disable_on_destroy = false
}

resource "google_firebase_android_app" "push" {
  provider        = google-beta
  project         = google_firebase_project.push.project
  display_name    = var.app_display_name
  package_name    = var.android_package
  deletion_policy = "PREVENT"

  depends_on = [google_project_service.runtime]

  lifecycle {
    prevent_destroy = true
  }
}

data "google_firebase_android_app_config" "push" {
  provider = google-beta
  project  = google_firebase_project.push.project
  app_id   = google_firebase_android_app.push.app_id
}

resource "google_project_iam_custom_role" "sender" {
  project     = google_project.push.project_id
  role_id     = "mobilePushSender"
  title       = "Mobile Push Sender"
  description = "Sends opaque notifications without administering Firebase or other projects."
  permissions = ["cloudmessaging.messages.create"]

  depends_on = [google_project_service.iam]
}

resource "google_project_iam_member" "sender" {
  for_each = local.sender_aliases
  project  = google_project.push.project_id
  role     = google_project_iam_custom_role.sender.name
  member   = var.senders[each.key]
}
