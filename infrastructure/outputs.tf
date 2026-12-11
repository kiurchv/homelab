# Infrastructure module outputs

# Nomad server address
output "nomad_address" {
  description = "Nomad server address"
  value       = "http://${module.maryshche.ip}:4646"
}

# Primary storage host (for CSI and other services)
output "primary_storage_host" {
  description = "Primary storage host IP address"
  value       = module.maryshche.ip
}

# Storage service account credentials
output "storage_credentials" {
  description = "Credentials for services to access storage (Nomad CSI, etc.)"
  value       = module.maryshche.storage_credentials
  sensitive   = true
}

# OCI node
output "oci_a1" {
  description = "OCI Ampere A1 node (Nomad server + client, GitHub Actions runner)"
  value       = module.oci_a1.node
}

# All hosts aggregated (for future use)
output "hosts" {
  description = "All infrastructure hosts"
  value = {
    synology = {
      maryshche = {
        hostname  = module.maryshche.hostname
        ip        = module.maryshche.ip
        scheduler = module.maryshche.scheduler
        hdd_db    = module.maryshche.hdd_db
      }
    }
    oci = {
      oci_a1 = module.oci_a1.node
    }
  }
}
