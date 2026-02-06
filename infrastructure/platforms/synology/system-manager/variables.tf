# System Manager sub-module variables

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
