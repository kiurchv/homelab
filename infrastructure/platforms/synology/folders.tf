# Create directories via SSH instead of Synology API
# This workaround avoids the bug in synology provider v0.6.1 where create_parents doesn't work

resource "null_resource" "infrastructure_folders" {
  # Trigger re-creation if IP or credentials change
  triggers = {
    host     = var.ip
    username = data.onepassword_item.admin_credentials.username
  }

  # Create directory structure via SSH
  provisioner "remote-exec" {
    inline = [
      # Infrastructure files (managed by Terraform)
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S mkdir -p /volume1/infrastructure/startup-scripts",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S mkdir -p /volume1/infrastructure/hdd_db/bin",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S chmod 755 /volume1/infrastructure",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S chmod 755 /volume1/infrastructure/startup-scripts",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S chmod 755 /volume1/infrastructure/hdd_db",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S chmod 755 /volume1/infrastructure/hdd_db/bin",

      # Overlay root (mirrors root filesystem structure, bind-mounted)
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S mkdir -p /volume1/overlay-root/etc/nix",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S mkdir -p /volume1/overlay-root/etc/system-manager/modules",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S mkdir -p /volume1/overlay-root/var/lib/nomad",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S mkdir -p /volume1/overlay-root/var/lib/containers",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S chmod 755 /volume1/overlay-root",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S chmod 755 /volume1/overlay-root/etc",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S chmod 755 /volume1/overlay-root/etc/nix",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S chmod 755 /volume1/overlay-root/etc/system-manager",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S chmod 755 /volume1/overlay-root/etc/system-manager/modules",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S chmod 755 /volume1/overlay-root/var",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S chmod 755 /volume1/overlay-root/var/lib",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S chmod 755 /volume1/overlay-root/var/lib/nomad",
      "echo '${data.onepassword_item.admin_credentials.password}' | sudo -S chmod 755 /volume1/overlay-root/var/lib/containers"
    ]

    connection {
      type     = "ssh"
      host     = var.ip
      user     = data.onepassword_item.admin_credentials.username
      password = data.onepassword_item.admin_credentials.password
    }
  }
}
