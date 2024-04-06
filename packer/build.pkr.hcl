build {
  sources = [
    "source.arm-image.raspios-bullseye-arm64"
  ]

  # # Remove default user
  # provisioner "shell" {
  #   inline = [
  #     "deluser --remove-home pi"
  #   ]
  # }

  # Enable ssh service
  provisioner "shell" {
    inline = [
      "systemctl enable ssh"
    ]
  }

  # Install cloud-init and disable dhcpcd since it has a conflict with cloud-init network config
  provisioner "shell" {
    inline = [
      "apt-get update",
      "apt-get install -y cloud-init",
      "systemctl mask dhcpcd"
    ]
  }

  # Upload all static configuration files.
  provisioner "file" {
    source      = "overlay"
    destination = "/tmp/"
  }

  # The configuration folder is structured so that copying it to /
  # will place the files in the correct location.
  provisioner "shell" {
    inline = [
      "cp -r /tmp/overlay/* /",
      "rm -rf /tmp/overlay"
    ]
  }

  # Generate meta-data file
  provisioner "file" {
    destination = "/boot/meta-data"
    content = yamlencode({
      instance-id = uuidv4(),
    })
  }

  # Generate user-data file
  provisioner "file" {
    destination = "/boot/user-data"
    content = templatefile("${path.root}/templates/user-data.pkrtpl.hcl", {
      hostname      = var.hostname
      locale        = var.locale
      timezone      = var.timezone
      username      = var.username
      ssh_import_id = var.ssh_import_id
      sources       = var.apt_sources
      packages      = var.packages
    })
  }

  # OS preparations for k3s: https://docs.k3s.io/advanced#raspberry-pi
  provisioner "shell" {
    inline = [
      # Enable cgroups
      "sed -i '1s/$/ cgroup_memory=1 cgroup_enable=memory/' /boot/cmdline.txt"
    ]
  }

  # Prepare dirs for k3s config files
  provisioner "shell" {
    inline = [
      "mkdir -p /var/lib/rancher/k3s/server",
      "mkdir -p /etc/rancher/k3s"
    ]
  }

  # Pre-set k3s server token
  provisioner "file" {
    destination = "/var/lib/rancher/k3s/server/token"
    content     = "${var.k3s_server_token}\n"
  }

  # Generate k3s config file
  provisioner "file" {
    destination = "/etc/rancher/k3s/config.yaml"
    content = templatefile("${path.root}/templates/k3s/config.yaml.pkrtpl.hcl", {
      disable     = var.k3s_disable
      node_labels = var.k3s_node_labels
    })
  }

  # Set proper mode for k3s config files
  provisioner "shell" {
    inline = [
      "chmod 600 /var/lib/rancher/k3s/server/token",
      "chmod 600 /etc/rancher/k3s/config.yaml"
    ]
  }

  # Install k3s service
  provisioner "shell" {
    environment_vars = [
      "INSTALL_K3S_CHANNEL=${var.k3s_channel}",
      "INSTALL_K3S_SKIP_START=true"
    ]

    inline = [
      "curl -sfL https://get.k3s.io | sh -s -"
    ]
  }
}
