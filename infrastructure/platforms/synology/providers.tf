# Synology DSM API provider configuration

provider "synology" {
  host            = "https://${var.ip}:5001"
  user            = local.admin_username
  password        = local.admin_password
  skip_cert_check = true
}
