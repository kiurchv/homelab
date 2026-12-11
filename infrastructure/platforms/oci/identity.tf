# Compartment: keeps the node's resources apart from anything else in the
# tenancy, so they are easy to find, budget and delete.

resource "oci_identity_compartment" "homelab" {
  compartment_id = var.tenancy_ocid
  name           = var.compartment_name
  description    = "Homelab: ${var.hostname} and its network (managed by Terraform)"
  # Lets `terraform destroy` delete the compartment, not just forget it.
  enable_delete = true
}

locals {
  compartment_id = oci_identity_compartment.homelab.id
}
