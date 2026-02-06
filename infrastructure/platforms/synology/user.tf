# Storage user provisioning on Synology DSM

# Create storage user (e.g., for CSI) if enabled and create_user is true
# Note: This is idempotent - once created, Terraform won't try to recreate it
resource "synology_api" "create_storage_user" {
  count = var.storage_credentials.enabled && var.storage_credentials.create_user ? 1 : 0

  api     = "SYNO.Core.User"
  method  = "create"
  version = 1

  parameters = {
    name        = var.storage_credentials.username
    password    = random_password.storage_user[0].result
    email       = var.storage_credentials.email
    description = var.storage_credentials.description
  }

  lifecycle {
    ignore_changes = all
  }
}
