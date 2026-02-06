module "synology-csi" {
  source = "./synology-csi"

  synology_host     = var.infrastructure.primary_storage_host
  synology_username = var.infrastructure.storage_credentials.username
  synology_password = var.infrastructure.storage_credentials.password
}
