provider "google" {
  project = var.project_id
  region  = var.gcp_region
}

provider "google-beta" {
  project               = var.project_id
  region                = var.gcp_region
  user_project_override = true
}

provider "google" {
  alias                 = "bootstrap"
  project               = var.project_id
  region                = var.gcp_region
  user_project_override = false
}
