# Synology NAS - maryshche
# Role: Primary storage and compute node, Nomad client, iSCSI target

module "maryshche" {
  source = "./platforms/synology"

  hostname             = "maryshche"
  ip                   = "192.168.10.2"
  onepassword_vault_id = var.onepassword_vault_id

  # Credentials configuration
  admin_credentials = {
    onepassword_title = "Maryshche"
  }

  storage_credentials = {
    enabled = true
  }

  # HDD Database configuration
  hdd_db_version = "v3.6.119" # Pin to latest stable release
  hdd_db_enabled = true
}
