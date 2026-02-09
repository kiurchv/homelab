data "nomad_plugin" "synology" {
  plugin_id        = "csi.san.synology.com"
  wait_for_healthy = true
}

resource "nomad_csi_volume" "qbittorrent-data" {
  namespace    = "media-server"
  plugin_id    = data.nomad_plugin.synology.plugin_id
  volume_id    = "qbittorrent-data"
  name         = "qbittorrent-data"
  capacity_min = "1GiB"
  capacity_max = "1GiB"

  capability {
    access_mode     = "single-node-writer"
    attachment_mode = "file-system"
  }

  mount_options {
    fs_type = "btrfs"
  }

  parameters = {
    protocol = "iscsi"
    location = "/volume1"
  }
}
