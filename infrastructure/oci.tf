# Oracle Cloud (OCI) Always Free Ampere A1 VM - oci-a1
# Role: Nomad client (arm64) of the homelab cluster, joined through the
# MikroTik Back To Home WireGuard tunnel,
# in node pool "oci". Runs the self-hosted GitHub Actions runner
# (cluster/ci) and, later, demo deployments. See docs/oci-node.md.

module "oci_a1" {
  source = "./platforms/oci"

  hostname = "oci-a1"

  tenancy_ocid     = data.dotenv.config.entries["OCI_TENANCY_OCID"]
  user_ocid        = data.dotenv.config.entries["OCI_USER_OCID"]
  fingerprint      = data.dotenv.config.entries["OCI_FINGERPRINT"]
  private_key_path = pathexpand(data.dotenv.config.entries["OCI_PRIVATE_KEY_PATH"])
  region           = data.dotenv.config.entries["OCI_REGION"]

  ssh_public_key = data.dotenv.config.entries["OCI_SSH_PUBLIC_KEY"]
  # Public SSH, comma-separated CIDRs, e.g. "203.0.113.7/32". Without it,
  # reach the node with `nomad alloc exec` or the OCI console.
  admin_cidrs = compact([for c in split(",", lookup(data.dotenv.config.entries, "OCI_ADMIN_CIDRS", "")) : trimspace(c)])

  # Join the homelab Nomad cluster on maryshche through the router's Back
  # To Home VPN; the file is the output of show-client-config.
  wireguard_config      = file(pathexpand(data.dotenv.config.entries["OCI_WIREGUARD_CONFIG_PATH"]))
  wireguard_allowed_ips = ["${module.maryshche.ip}/32"]
  nomad_servers         = ["${module.maryshche.ip}:4647"]
  # Must not be newer than maryshche's Nomad (`nomad version` there).
  nomad_version = data.dotenv.config.entries["OCI_NOMAD_VERSION"]

  # Optional: alert on any billable usage.
  budget_alert_email = lookup(data.dotenv.config.entries, "OCI_BUDGET_ALERT_EMAIL", "")

  # Always Free limit since 2026-06-15: 2 OCPU / 12 GB in total.
  ocpus     = 2
  memory_gb = 12

  # 200 GB of boot + block volume is free in total.
  boot_volume_gb = 100
}
