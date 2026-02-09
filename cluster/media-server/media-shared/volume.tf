data "nomad_plugin" "synology" {
  plugin_id        = "csi.san.synology.com"
  wait_for_healthy = true
}

resource "nomad_csi_volume" "media-shared" {
  depends_on = [data.nomad_plugin.synology]

  lifecycle {
    prevent_destroy = true
  }

  namespace    = "media-server"
  plugin_id    = data.nomad_plugin.synology.plugin_id
  volume_id    = "media-shared"
  name         = "media-shared"
  capacity_min = "500GiB"
  capacity_max = "500GiB"

  capability {
    access_mode     = "multi-node-multi-writer"
    attachment_mode = "file-system"
  }

  mount_options {
    fs_type = "nfs"
  }

  parameters = {
    protocol = "nfs"
    location = "/volume2"
  }
}
