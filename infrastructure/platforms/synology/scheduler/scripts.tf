# Upload scheduler scripts to Synology NAS

locals {
  # Path to startup scripts in the module
  startup_scripts_path = "${path.module}/scripts"

  # Get all shell scripts from the scripts directory
  startup_scripts_local = fileset(local.startup_scripts_path, "*.sh")

  # Combine local scripts with HDD DB script (if provided)
  startup_scripts_dynamic = var.hdd_db_startup_script_content != null ? {
    (var.hdd_db_startup_script_filename) = var.hdd_db_startup_script_content
  } : {}

  # All scripts to deploy (local files)
  startup_scripts_files = {
    for script in local.startup_scripts_local :
    script => file("${local.startup_scripts_path}/${script}")
  }

  # Merge local and dynamic scripts
  all_startup_scripts = merge(local.startup_scripts_files, local.startup_scripts_dynamic)
}

# Upload each startup script to infrastructure shared folder on the NAS via SSH
resource "null_resource" "startup_scripts" {
  for_each = local.all_startup_scripts

  triggers = {
    content = md5(each.value)
    host    = var.ip
  }

  provisioner "remote-exec" {
    inline = [
      "cat > /tmp/${each.key} << 'EOFSCRIPT'\n${each.value}\nEOFSCRIPT",
      "echo '${var.ssh_password}' | sudo -S mv -f /tmp/${each.key} /volume1/infrastructure/startup-scripts/${each.key}",
      "echo '${var.ssh_password}' | sudo -S chmod +x /volume1/infrastructure/startup-scripts/${each.key}"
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
