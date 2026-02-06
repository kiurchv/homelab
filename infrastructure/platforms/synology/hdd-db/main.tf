# Synology HDD Database script deployment
# Downloads and deploys the syno_hdd_db script for drive compatibility

locals {
  hdd_db_base_url = "https://raw.githubusercontent.com/007revad/Synology_HDD_db/${var.hdd_db_version}"
}

# Download all HDD database files via SSH
resource "null_resource" "hdd_db_files" {
  count = var.hdd_db_enabled ? 1 : 0

  triggers = {
    version = var.hdd_db_version
    host    = var.ip
  }

  provisioner "remote-exec" {
    inline = [
      # Download to /tmp first
      "curl -sL ${local.hdd_db_base_url}/syno_hdd_db.sh -o /tmp/syno_hdd_db.sh",
      "curl -sL ${local.hdd_db_base_url}/syno_hdd_vendor_ids.txt -o /tmp/syno_hdd_vendor_ids.txt",
      "curl -sL ${local.hdd_db_base_url}/bin/dtc -o /tmp/dtc",
      "curl -sL ${local.hdd_db_base_url}/bin/dhm_tool -o /tmp/dhm_tool",
      # Move to target with sudo
      "echo '${var.ssh_password}' | sudo -S mv -f /tmp/syno_hdd_db.sh /volume1/infrastructure/hdd_db/syno_hdd_db.sh",
      "echo '${var.ssh_password}' | sudo -S mv -f /tmp/syno_hdd_vendor_ids.txt /volume1/infrastructure/hdd_db/syno_hdd_vendor_ids.txt",
      "echo '${var.ssh_password}' | sudo -S mv -f /tmp/dtc /volume1/infrastructure/hdd_db/bin/dtc",
      "echo '${var.ssh_password}' | sudo -S mv -f /tmp/dhm_tool /volume1/infrastructure/hdd_db/bin/dhm_tool",
      # Make executables
      "echo '${var.ssh_password}' | sudo -S chmod +x /volume1/infrastructure/hdd_db/syno_hdd_db.sh",
      "echo '${var.ssh_password}' | sudo -S chmod +x /volume1/infrastructure/hdd_db/bin/dtc",
      "echo '${var.ssh_password}' | sudo -S chmod +x /volume1/infrastructure/hdd_db/bin/dhm_tool"
    ]

    connection {
      type     = "ssh"
      host     = var.ip
      user     = var.ssh_user
      password = var.ssh_password
    }
  }

  depends_on = [var.folders_created]
}
