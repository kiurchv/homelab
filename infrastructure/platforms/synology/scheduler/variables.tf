# Scheduler sub-module variables

variable "hostname" {
  description = "Hostname of the Synology NAS"
  type        = string
}

variable "ip" {
  description = "IP address of the Synology NAS"
  type        = string
}

# HDD Database startup script (from hdd-db module)
variable "hdd_db_startup_script_content" {
  description = "Content of the HDD DB startup script (from hdd-db module output)"
  type        = string
  default     = null
}

variable "hdd_db_startup_script_filename" {
  description = "Filename for the HDD DB startup script (from hdd-db module output)"
  type        = string
  default     = null
}

variable "folders_created" {
  description = "Dependency on parent folder creation"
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
