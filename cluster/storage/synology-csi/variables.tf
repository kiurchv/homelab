# Synology CSI variables

variable "synology_host" {
  description = "Synology DSM host IP address (from infrastructure module)"
  type        = string
}

variable "synology_username" {
  description = "Synology DSM username for Nomad (from infrastructure module)"
  type        = string
  sensitive   = true
}

variable "synology_password" {
  description = "Synology DSM password for Nomad (from infrastructure module)"
  type        = string
  sensitive   = true
}

resource "nomad_variable" "synology-csi" {
  path      = "nomad/jobs/synology-csi"
  namespace = "storage"

  items = {
    client_host     = var.synology_host
    client_username = var.synology_username
    client_password = var.synology_password
  }
}
