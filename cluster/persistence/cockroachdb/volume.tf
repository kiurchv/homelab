data "nomad_plugin" "synology" {
  plugin_id        = "csi.san.synology.com"
  wait_for_healthy = true
}

resource "nomad_csi_volume" "cockroach-data" {
  depends_on = [data.nomad_plugin.synology]

  lifecycle {
    prevent_destroy = true
  }

  namespace    = "persistence"
  plugin_id    = data.nomad_plugin.synology.plugin_id
  volume_id    = "cockroach-data"
  name         = "cockroach-data"
  capacity_min = "10GiB"
  capacity_max = "10GiB"

  capability {
    access_mode     = "single-node-writer"
    attachment_mode = "file-system"
  }

  mount_options {
    fs_type = "btrfs"
  }

  parameters = {
    location = "/volume1"
  }
}
