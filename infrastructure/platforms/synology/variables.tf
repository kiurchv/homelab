# Synology platform module variables

# Host identity
variable "hostname" {
  description = "Hostname of the Synology NAS"
  type        = string
}

variable "ip" {
  description = "IP address of the Synology NAS"
  type        = string
}

# 1Password configuration
variable "onepassword_vault_id" {
  description = "1Password vault ID for storing credentials"
  type        = string
}

# Admin credentials configuration
variable "admin_credentials" {
  description = "Admin credentials configuration for 1Password"
  type = object({
    onepassword_title = string
  })
}

# Storage service account credentials configuration
variable "storage_credentials" {
  description = "Storage service account credentials configuration (for CSI and other storage services)"
  type = object({
    enabled     = bool
    create_user = optional(bool, true)
    username    = optional(string, "csi")
    email       = optional(string, "csi@localhost")
    description = optional(string, "Storage service account for CSI and other services")
  })
  default = {
    enabled     = false
    create_user = true
    username    = "csi"
    email       = "csi@localhost"
    description = "Storage service account for CSI and other services"
  }
}

# HDD Database configuration
variable "hdd_db_version" {
  description = "Version/tag of Synology_HDD_db to deploy (e.g., 'v3.6.111' or 'main')"
  type        = string
  default     = "main"
}

variable "hdd_db_enabled" {
  description = "Enable HDD database patching at boot"
  type        = bool
  default     = true
}
