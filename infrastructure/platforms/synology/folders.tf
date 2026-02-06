# Create directories via SSH instead of Synology API
# This workaround avoids the bug in synology provider v0.6.1 where create_parents doesn't work

resource "null_resource" "infrastructure_folders" {
  # Trigger re-creation if IP or credentials change
  triggers = {
    host     = var.ip
    username = local.admin_username
  }

  # Create directory structure via SSH
  provisioner "remote-exec" {
    inline = [
      # Infrastructure files (managed by Terraform)
      "echo '${local.admin_password}' | sudo -S mkdir -p /volume1/infrastructure/startup-scripts",
      "echo '${local.admin_password}' | sudo -S mkdir -p /volume1/infrastructure/hdd_db/bin",
      "echo '${local.admin_password}' | sudo -S chmod 755 /volume1/infrastructure",
      "echo '${local.admin_password}' | sudo -S chmod 755 /volume1/infrastructure/startup-scripts",
      "echo '${local.admin_password}' | sudo -S chmod 755 /volume1/infrastructure/hdd_db",
      "echo '${local.admin_password}' | sudo -S chmod 755 /volume1/infrastructure/hdd_db/bin",

      # Overlay root (mirrors root filesystem structure, bind-mounted)
      "echo '${local.admin_password}' | sudo -S mkdir -p /volume1/overlay-root/etc/nix",
      "echo '${local.admin_password}' | sudo -S mkdir -p /volume1/overlay-root/etc/system-manager/modules",
      "echo '${local.admin_password}' | sudo -S mkdir -p /volume1/overlay-root/var/lib/nomad",
      "echo '${local.admin_password}' | sudo -S mkdir -p /volume1/overlay-root/var/lib/containers",
      "echo '${local.admin_password}' | sudo -S chmod 755 /volume1/overlay-root",
      "echo '${local.admin_password}' | sudo -S chmod 755 /volume1/overlay-root/etc",
      "echo '${local.admin_password}' | sudo -S chmod 755 /volume1/overlay-root/etc/nix",
      "echo '${local.admin_password}' | sudo -S chmod 755 /volume1/overlay-root/etc/system-manager",
      "echo '${local.admin_password}' | sudo -S chmod 755 /volume1/overlay-root/etc/system-manager/modules",
      "echo '${local.admin_password}' | sudo -S chmod 755 /volume1/overlay-root/var",
      "echo '${local.admin_password}' | sudo -S chmod 755 /volume1/overlay-root/var/lib",
      "echo '${local.admin_password}' | sudo -S chmod 755 /volume1/overlay-root/var/lib/nomad",
      "echo '${local.admin_password}' | sudo -S chmod 755 /volume1/overlay-root/var/lib/containers"
    ]

    connection {
      type     = "ssh"
      host     = var.ip
      user     = local.admin_username
      password = local.admin_password
    }
  }
}
