# System Manager Configuration Management
# Uploads and manages system-manager flake configuration for Nomad, Podman, and Nix

locals {
  # Base path for system-manager on Synology
  # Located in overlay-root which mirrors root filesystem structure
  system_manager_base_path = "/volume1/overlay-root/etc/system-manager"

  # Module files to upload
  module_files = {
    "iptables-wrapper.nix" = file("${path.module}/modules/iptables-wrapper.nix")
    "nix-config.nix"       = file("${path.module}/modules/nix-config.nix")
    "nomad.nix"            = file("${path.module}/modules/nomad.nix")
    "podman.nix"           = file("${path.module}/modules/podman.nix")
  }
}

# Upload flake.nix via SSH
resource "null_resource" "flake" {
  triggers = {
    content = md5(file("${path.module}/flake.nix"))
    host    = var.ip
  }

  provisioner "remote-exec" {
    inline = [
      "cat > /tmp/flake.nix << 'EOFFLAKE'\n${file("${path.module}/flake.nix")}\nEOFFLAKE",
      "echo '${var.ssh_password}' | sudo -S mv -f /tmp/flake.nix ${local.system_manager_base_path}/flake.nix"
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

# Upload each module file via SSH
resource "null_resource" "modules" {
  for_each = local.module_files

  triggers = {
    content = md5(each.value)
    host    = var.ip
  }

  provisioner "remote-exec" {
    inline = [
      "cat > /tmp/${each.key} << 'EOFMODULE'\n${each.value}\nEOFMODULE",
      "echo '${var.ssh_password}' | sudo -S mv -f /tmp/${each.key} ${local.system_manager_base_path}/modules/${each.key}"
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
