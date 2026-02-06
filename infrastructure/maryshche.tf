# Synology NAS - maryshche
# Role: Primary storage and compute node, Nomad client, iSCSI target

module "maryshche" {
  source = "./platforms/synology"

  hostname       = "maryshche"
  ip             = "192.168.10.2"
  admin_username = data.dotenv.config.entries["SYNOLOGY_USERNAME"]
  admin_password = data.dotenv.config.entries["SYNOLOGY_PASSWORD"]

  storage_credentials = {
    enabled = true
  }

  # HDD Database configuration
  hdd_db_version = "v3.6.119" # Pin to latest stable release
  hdd_db_enabled = true
}
