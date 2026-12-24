mock_provider "google" {}

variables {
  project_id = "example-project"
  node_volume_identities = {
    example = { service_account_id = "example-node-volume" }
  }
}

run "one_account_per_node" {
  command = plan
  module {
    source = "./configs/node-volume-storage"
  }
  assert {
    condition     = length(google_service_account.node_volume) == 1 && nonsensitive(google_service_account.node_volume["example"].account_id) == "example-node-volume"
    error_message = "Each entry must create exactly its own account."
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
    condition     = length(google_service_account.node_volume) == 0
    error_message = "The default must create nothing."
  }
}

run "reject_invalid_account_id" {
  command = plan
  module {
    source = "./configs/node-volume-storage"
  }
  variables {
    node_volume_identities = {
      one = { service_account_id = "no" }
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
      one = { service_account_id = "example-node-volume" }
      two = { service_account_id = "example-node-volume" }
    }
  }
  expect_failures = [var.node_volume_identities]
}
