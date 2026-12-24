mock_provider "google" {}

variables {
  project_id = "example-project"
  node_volume_identities = {
    example = {
      service_account_id = "example-node-volume"
      bucket_name        = "example-private-bucket"
      folder_path        = "service/data/"
      public_certificates = {
        first  = "-----BEGIN CERTIFICATE-----\nZXhhbXBsZQ==\n-----END CERTIFICATE-----\n"
        second = "-----BEGIN CERTIFICATE-----\nc2Vjb25k\n-----END CERTIFICATE-----\n"
      }
    }
  }
}

run "identity_reaches_one_folder" {
  command = plan
  module {
    source = "./configs/node-volume-storage"
  }
  assert {
    condition     = length(google_storage_managed_folder_iam_member.node_volume) == 1 && google_storage_managed_folder_iam_member.node_volume["example"].role == "roles/storage.objectUser" && nonsensitive(google_storage_managed_folder.node_volume["example"].name) == "service/data/"
    error_message = "A node identity must have exactly one grant, on its own managed folder."
  }
  assert {
    condition     = google_storage_managed_folder.node_volume["example"].deletion_policy == "ABANDON" && !google_storage_managed_folder.node_volume["example"].force_destroy
    error_message = "The managed folder must stay when an entry is removed."
  }
  assert {
    condition     = length(google_service_account_key.node_volume) == 2 && nonsensitive(base64decode(google_service_account_key.node_volume["example/second"].public_key_data) == var.node_volume_identities["example"].public_certificates["second"])
    error_message = "Every supplied certificate must be its own key, so that two can overlap."
  }
}

run "default_creates_nothing" {
  command = plan
  module {
    source = "./configs/node-volume-storage"
  }
  variables {
    node_volume_identities = {}
  }
  assert {
    condition     = length(google_service_account.node_volume) == 0 && length(google_storage_managed_folder.node_volume) == 0 && length(google_storage_managed_folder_iam_member.node_volume) == 0 && length(google_service_account_key.node_volume) == 0
    error_message = "The default must create nothing."
  }
}

run "grant_belongs_to_the_node_account" {
  command = apply
  module {
    source = "./configs/node-volume-storage"
  }
  assert {
    condition     = google_storage_managed_folder_iam_member.node_volume["example"].member == "serviceAccount:${google_service_account.node_volume["example"].email}"
    error_message = "The grant must go to the account of the same node."
  }
}

run "reject_top_level_folder" {
  command = plan
  module {
    source = "./configs/node-volume-storage"
  }
  variables {
    node_volume_identities = {
      example = {
        service_account_id  = "example-node-volume"
        bucket_name         = "example-private-bucket"
        folder_path         = "service/"
        public_certificates = { first = "-----BEGIN CERTIFICATE-----\nZXhhbXBsZQ==\n-----END CERTIFICATE-----\n" }
      }
    }
  }
  expect_failures = [var.node_volume_identities]
}

run "reject_whole_bucket" {
  command = plan
  module {
    source = "./configs/node-volume-storage"
  }
  variables {
    node_volume_identities = {
      example = {
        service_account_id  = "example-node-volume"
        bucket_name         = "example-private-bucket"
        folder_path         = ""
        public_certificates = { first = "-----BEGIN CERTIFICATE-----\nZXhhbXBsZQ==\n-----END CERTIFICATE-----\n" }
      }
    }
  }
  expect_failures = [var.node_volume_identities]
}

run "reject_private_key" {
  command = plan
  module {
    source = "./configs/node-volume-storage"
  }
  variables {
    node_volume_identities = {
      example = {
        service_account_id  = "example-node-volume"
        bucket_name         = "example-private-bucket"
        folder_path         = "service/data/"
        public_certificates = { first = "-----BEGIN CERTIFICATE-----\nZXhhbXBsZQ==\n-----END CERTIFICATE-----\n-----BEGIN PRIVATE KEY-----\n" }
      }
    }
  }
  expect_failures = [var.node_volume_identities]
}

run "reject_nested_folders" {
  command = plan
  module {
    source = "./configs/node-volume-storage"
  }
  variables {
    node_volume_identities = {
      one = {
        service_account_id  = "example-node-volume"
        bucket_name         = "example-private-bucket"
        folder_path         = "service/data/"
        public_certificates = { first = "-----BEGIN CERTIFICATE-----\nZXhhbXBsZQ==\n-----END CERTIFICATE-----\n" }
      }
      two = {
        service_account_id  = "example-node-other"
        bucket_name         = "example-private-bucket"
        folder_path         = "service/data/inner/"
        public_certificates = { first = "-----BEGIN CERTIFICATE-----\nZXhhbXBsZQ==\n-----END CERTIFICATE-----\n" }
      }
    }
  }
  expect_failures = [var.node_volume_identities]
}

run "reject_shared_account" {
  command = plan
  module {
    source = "./configs/node-volume-storage"
  }
  variables {
    node_volume_identities = {
      one = {
        service_account_id  = "example-node-volume"
        bucket_name         = "example-private-bucket"
        folder_path         = "service/data/"
        public_certificates = { first = "-----BEGIN CERTIFICATE-----\nZXhhbXBsZQ==\n-----END CERTIFICATE-----\n" }
      }
      two = {
        service_account_id  = "example-node-volume"
        bucket_name         = "example-private-bucket"
        folder_path         = "service/other/"
        public_certificates = { first = "-----BEGIN CERTIFICATE-----\nZXhhbXBsZQ==\n-----END CERTIFICATE-----\n" }
      }
    }
  }
  expect_failures = [var.node_volume_identities]
}
