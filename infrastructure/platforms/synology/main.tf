# Synology platform sub-modules

# HDD Database bootstrap
module "hdd_db" {
  source = "./hdd-db"

  hdd_db_version  = var.hdd_db_version
  hdd_db_enabled  = var.hdd_db_enabled
  folders_created = null_resource.infrastructure_folders.id
  ip              = var.ip
  ssh_user        = data.onepassword_item.admin_credentials.username
  ssh_password    = data.onepassword_item.admin_credentials.password
}

# System Manager configuration (Nomad, Podman, Nix)
module "system_manager" {
  source = "./system-manager"

  folders_created = null_resource.infrastructure_folders.id
  ip              = var.ip
  ssh_user        = data.onepassword_item.admin_credentials.username
  ssh_password    = data.onepassword_item.admin_credentials.password
}

# Scheduler with startup scripts
module "scheduler" {
  source = "./scheduler"

  hostname                       = var.hostname
  ip                             = var.ip
  hdd_db_startup_script_content  = module.hdd_db.startup_script_content
  hdd_db_startup_script_filename = module.hdd_db.startup_script_filename
  folders_created                = null_resource.infrastructure_folders.id
  ssh_user                       = data.onepassword_item.admin_credentials.username
  ssh_password                   = data.onepassword_item.admin_credentials.password
}
