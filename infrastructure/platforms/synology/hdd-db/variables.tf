# HDD Database sub-module variables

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

variable "folders_created" {
  description = "Dependency on parent folder creation"
  type        = string
}

variable "ip" {
  description = "IP address of the Synology NAS"
  type        = string
}

variable "ssh_user" {
  description = "SSH username"
  type        = string
}

variable "ssh_password" {
  description = "SSH password"
  type        = string
  sensitive   = true
}
