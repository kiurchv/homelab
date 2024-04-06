variable "hostname" {
  type = string
}

variable "locale" {
  type = string
}

variable "timezone" {
  type = string
}

variable "username" {
  type = string
}

variable "ssh_import_id" {
  type    = list(string)
  default = []
}

variable "apt_sources" {
  type = map(
    object({
      source    = string
      # keyid     = string
      key       = string
      # keyserver = string
      # filename  = string
      # append    = bool
    })
  )
}

variable "packages" {
  type    = list(string)
  default = []
}

variable "k3s_channel" {
  type    = string
  default = "stable"
}

variable "k3s_server_token" {
  type      = string
  sensitive = true
}

variable "k3s_disable" {
  type    = list(string)
  default = []
}

variable "k3s_node_labels" {
  type    = list(string)
  default = []
}
