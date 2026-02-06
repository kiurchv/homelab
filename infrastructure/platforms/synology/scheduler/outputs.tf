# Scheduler sub-module outputs

output "startup_scripts_deployed" {
  description = "List of startup scripts deployed to the NAS"
  value       = keys(null_resource.startup_scripts)
}

output "startup_event_name" {
  description = "Name of the boot-time scheduler event"
  value       = synology_core_event.startup.name
}
