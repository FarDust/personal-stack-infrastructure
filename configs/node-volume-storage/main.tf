# One account per node. Its folder, grant and key are made by hand; as decided in docs/adr/node_volume_identity_adr.md
resource "google_service_account" "node_volume" {
  for_each     = toset(nonsensitive(keys(var.node_volume_identities)))
  project      = var.project_id
  account_id   = var.node_volume_identities[each.key].service_account_id
  display_name = "Node volume access"
  description  = "Reads and writes one managed folder for the volume plugin of one node."
}
