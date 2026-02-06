# Synology platform module outputs

output "folders_created" {
  description = "Trigger for folder creation dependency"
  value       = null_resource.infrastructure_folders.id
}

output "hostname" {
  description = "Hostname of the Synology NAS"
  value       = var.hostname
}

output "ip" {
  description = "IP address of the Synology NAS"
  value       = var.ip
}

output "scheduler" {
  description = "Scheduler module outputs"
  value = {
    startup_scripts_deployed = module.scheduler.startup_scripts_deployed
    startup_event_name       = module.scheduler.startup_event_name
  }
}

output "hdd_db" {
  description = "HDD Database module outputs"
  value = {
    version = module.hdd_db.version
    enabled = module.hdd_db.enabled
  }
}

output "storage_credentials" {
  description = "Storage service account credentials (if enabled)"
  value = var.storage_credentials.enabled ? {
    username = var.storage_credentials.username
    password = random_password.storage_user[0].result
  } : null
  sensitive = true
}
