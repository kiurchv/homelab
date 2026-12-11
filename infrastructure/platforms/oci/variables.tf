# OCI platform module variables

# Host identity
variable "hostname" {
  description = "Hostname of the VM (also its display name in OCI)"
  type        = string
}

# OCI API credentials (from .env.local)
variable "user_ocid" {
  type = string
}

variable "fingerprint" {
  description = "Fingerprint of the OCI API key"
  type        = string
}

variable "private_key_path" {
  description = "Path to the OCI API private key (PEM)"
  type        = string
}

variable "region" {
  description = "Home region, e.g. eu-frankfurt-1. Always Free A1 only works in the home region."
  type        = string
}

variable "tenancy_ocid" {
  description = "Tenancy OCID; parent of the compartment created here"
  type        = string
}

variable "compartment_name" {
  description = "Compartment created for everything in this module"
  type        = string
  default     = "homelab"
}

# Cost guard
variable "budget_alert_email" {
  description = "Email for the budget alert; empty disables the budget"
  type        = string
  default     = ""
}

variable "budget_amount" {
  description = "Monthly budget in the account currency; the alert fires on any actual spend"
  type        = number
  default     = 1
}

# Access
variable "ssh_public_key" {
  description = "Public key authorized for the ubuntu user"
  type        = string
}

variable "admin_cidrs" {
  description = "CIDRs allowed to reach public SSH (22/tcp). Empty: SSH only over the WireGuard tunnel."
  type        = list(string)
  default     = []
}

# Homelab Nomad cluster membership
variable "wireguard_config" {
  description = "WireGuard client config of the node's Back To Home user on the MikroTik router (output of show-client-config)"
  type        = string
  sensitive   = true
}

variable "wireguard_allowed_ips" {
  description = "What the node routes into the tunnel; everything else (GitHub, apt) goes out directly from OCI"
  type        = list(string)
  default     = ["192.168.10.2/32"]
}

variable "nomad_servers" {
  description = "Nomad server RPC addresses, reachable through the WireGuard tunnel, e.g. [\"192.168.10.2:4647\"]"
  type        = list(string)
}

variable "nomad_version" {
  description = "Nomad version for the client, e.g. 1.10.5. Must not be newer than the servers (`nomad version` on maryshche)."
  type        = string
}

variable "public_ports" {
  description = "Extra ports opened to the internet, for demo deployments (e.g. { protocol = \"132\", port = 36412 } for an SCTP service)"
  type = list(object({
    protocol = string # "6" TCP, "17" UDP, "132" SCTP
    port     = number
  }))
  default = []
}

# Shape
variable "ocpus" {
  description = "OCPUs of VM.Standard.A1.Flex (Always Free total: 2)"
  type        = number
  default     = 2
}

variable "memory_gb" {
  description = "Memory of VM.Standard.A1.Flex in GB (Always Free total: 12)"
  type        = number
  default     = 12
}

variable "boot_volume_gb" {
  description = "Boot volume size in GB (Always Free total for boot + block: 200)"
  type        = number
  default     = 100
}

variable "availability_domain_index" {
  description = "Which availability domain to use. A1 capacity often runs out in one AD; try another one on 'Out of host capacity'."
  type        = number
  default     = 0
}

variable "vcn_cidr" {
  type    = string
  default = "10.42.0.0/16"
}

variable "subnet_cidr" {
  type    = string
  default = "10.42.1.0/24"
}
