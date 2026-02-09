data "nomad_plugin" "synology" {
  plugin_id        = "csi.san.synology.com"
  wait_for_healthy = true
}

resource "nomad_csi_volume" "jellyfin-config" {
  depends_on = [data.nomad_plugin.synology]

  lifecycle {
    prevent_destroy = true
  }

  namespace    = "media-server"
  plugin_id    = data.nomad_plugin.synology.plugin_id
  volume_id    = "jellyfin-config"
  name         = "jellyfin-config"
  capacity_min = "5GiB"
  capacity_max = "5GiB"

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
