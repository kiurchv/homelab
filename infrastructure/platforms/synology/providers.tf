# Synology DSM API provider configuration

provider "synology" {
  host            = "https://${var.ip}:5001"
  user            = data.onepassword_item.admin_credentials.username
  password        = data.onepassword_item.admin_credentials.password
  skip_cert_check = true
}
