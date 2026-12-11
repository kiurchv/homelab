# Keeps the Always Free VM from being reclaimed as idle.
#
# Oracle reclaims an Always Free instance when, over 7 days, ALL of these
# hold: CPU p95 < 20%, network < 20%, and (A1 shapes only) memory < 20%.
# Holding about 22% of the 12 GB in RAM breaks the memory condition at zero
# CPU cost. Not needed on a Pay As You Go account (OCI_KEEPALIVE=false); see
# docs/oci-node.md.

job "oci-keepalive" {
  node_pool   = "oci"
  datacenters = ["oci"]
  type        = "service"
  priority    = 10

  group "keepalive" {
    task "hold-memory" {
      driver = "raw_exec"

      config {
        command = "/usr/bin/stress-ng"
        # One worker maps 2700 MB, touches every page, then sleeps forever
        # (--vm-hang 0) without using CPU.
        args = ["--vm", "1", "--vm-bytes", "2700M", "--vm-keep", "--vm-hang", "0", "--timeout", "0"]
      }

      resources {
        cpu    = 50
        memory = 2900
      }
    }
  }
}
