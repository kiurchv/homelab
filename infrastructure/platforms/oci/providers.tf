# OCI provider configuration
#
# Credentials are passed in from .env.local by the parent module, like the
# Synology admin credentials. The API private key stays in its own file;
# only its path goes through Terraform.

provider "oci" {
  tenancy_ocid     = var.tenancy_ocid
  user_ocid        = var.user_ocid
  fingerprint      = var.fingerprint
  region           = var.region
  private_key_path = var.private_key_path
}
