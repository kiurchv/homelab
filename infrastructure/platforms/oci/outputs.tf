# OCI platform module outputs

output "node" {
  description = "The OCI node"
  value = {
    hostname   = var.hostname
    public_ip  = oci_core_instance.node.public_ip
    private_ip = oci_core_instance.node.private_ip
    shape      = "VM.Standard.A1.Flex ${var.ocpus} OCPU / ${var.memory_gb} GB"
    ssh        = length(var.admin_cidrs) > 0 ? "ssh ubuntu@${oci_core_instance.node.public_ip}" : "disabled (OCI_ADMIN_CIDRS)"
  }
}
