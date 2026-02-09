resource "nomad_job" "qbittorrent" {
  depends_on = [nomad_csi_volume.qbittorrent-data]

  jobspec = file("${path.module}/deploy/qbittorrent.nomad.hcl")

  purge_on_destroy = true

  hcl2 {
    vars = {
      qbittorrent_conf = data.local_file.qbittorrent_conf.content
    }
  }
}
