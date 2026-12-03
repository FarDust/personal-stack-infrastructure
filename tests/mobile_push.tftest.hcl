mock_provider "google" {}
mock_provider "google-beta" {}

variables {
  project_id       = "example-push-project"
  project_name     = "Example private push"
  android_package  = "invalid.example.privateapp"
  app_display_name = "Example private app"
  senders          = { operator = "user:operator@example.invalid" }
}

run "unbilled_project_with_message_only_sender" {
  command = plan
  module {
    source = "./configs/mobile-push"
  }
  assert {
    condition     = google_project.push.billing_account == null || google_project.push.billing_account == ""
    error_message = "Push must not associate a Cloud Billing account."
  }
  assert {
    condition     = google_project.push.deletion_policy == "PREVENT" && google_firebase_android_app.push.deletion_policy == "PREVENT"
    error_message = "Keep project and app registration protected against accidental destroy."
  }
  assert {
    condition     = google_project_iam_custom_role.sender.permissions == toset(["cloudmessaging.messages.create"]) && length(google_project_iam_member.sender) == 1
    error_message = "Sender grants must allow message creation only, through additive exact principals."
  }
  assert {
    condition     = length(google_project_service.runtime) == 3 && google_project_service.firebase_management.service == "firebase.googleapis.com" && !contains(keys(google_project_service.runtime), "firestore.googleapis.com")
    error_message = "Enable only messaging/installation APIs; no database, hosting, analytics or functions."
  }
}

run "reject_public_sender" {
  command = plan
  module {
    source = "./configs/mobile-push"
  }
  variables {
    senders = { public = "allUsers" }
  }
  expect_failures = [var.senders]
}

run "reject_wildcard_application" {
  command = plan
  module {
    source = "./configs/mobile-push"
  }
  variables {
    android_package = "invalid.example.*"
  }
  expect_failures = [var.android_package]
}

run "reject_overlong_project_display_name" {
  command = plan
  module {
    source = "./configs/mobile-push"
  }
  variables {
    project_name = "This display name is longer than thirty characters"
  }
  expect_failures = [var.project_name]
}
