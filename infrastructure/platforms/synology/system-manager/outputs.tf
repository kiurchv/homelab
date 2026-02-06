# System Manager sub-module outputs

output "flake_deployed" {
  description = "Whether the system-manager flake has been deployed"
  value       = null_resource.flake.id
}

output "modules_deployed" {
  description = "List of deployed module files"
  value       = keys(null_resource.modules)
}
