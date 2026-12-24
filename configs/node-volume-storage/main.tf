# One identity per node, limited to one managed folder; as decided in docs/adr/node_volume_identity_adr.md
locals {
  aliases = toset(nonsensitive(keys(var.node_volume_identities)))
  # One key per certificate, so that a new key works before the old one is removed.
  certificates = toset(nonsensitive(flatten([
    for alias, item in var.node_volume_identities : [for name in keys(item.public_certificates) : "${alias}/${name}"]
  ])))
}

resource "google_service_account" "node_volume" {
  for_each     = local.aliases
  project      = var.project_id
  account_id   = var.node_volume_identities[each.key].service_account_id
  display_name = "Node volume access"
  description  = "Reads and writes one managed folder for the volume plugin of one node."
}

resource "google_storage_managed_folder" "node_volume" {
  for_each        = local.aliases
  bucket          = var.node_volume_identities[each.key].bucket_name
  name            = var.node_volume_identities[each.key].folder_path
  deletion_policy = "ABANDON"
  force_destroy   = false
}

resource "google_storage_managed_folder_iam_member" "node_volume" {
  for_each       = local.aliases
  bucket         = google_storage_managed_folder.node_volume[each.key].bucket
  managed_folder = google_storage_managed_folder.node_volume[each.key].name
  role           = "roles/storage.objectUser"
  member         = "serviceAccount:${google_service_account.node_volume[each.key].email}"
}

# Only the certificate reaches Terraform. The private key is created on the node and never leaves it.
resource "google_service_account_key" "node_volume" {
  for_each           = local.certificates
  service_account_id = google_service_account.node_volume[split("/", each.key)[0]].name
  public_key_data = base64encode(
    var.node_volume_identities[split("/", each.key)[0]].public_certificates[split("/", each.key)[1]]
  )
}
