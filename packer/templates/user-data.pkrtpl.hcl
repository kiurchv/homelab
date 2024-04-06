#cloud-config
${yamlencode({
  hostname = hostname
  locale = locale
  timezone = timezone
  users = [
    {
      name = username
      groups = ["adm", "dialout", "cdrom", "sudo", "audio", "video", "plugdev", "games", "users", "input", "netdev", "spi", "i2c", "gpio"]
      sudo = ["ALL=(ALL) NOPASSWD: ALL"]
      ssh_import_id = ssh_import_id
    }
  ]
  ssh_pwauth = false
  apt = {
    preserve_sources_list = true
    sources = sources
  }
  package_update = true
  packages = packages
})}
