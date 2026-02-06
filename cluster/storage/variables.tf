# Storage module variables

variable "infrastructure" {
  description = "Infrastructure outputs from infrastructure module"
  type = object({
    primary_storage_host = string
    storage_credentials = object({
      username = string
      password = string
    })
  })
  sensitive = true
}
