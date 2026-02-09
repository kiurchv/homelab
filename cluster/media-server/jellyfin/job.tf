resource "nomad_job" "jellyfin" {
  jobspec = file("${path.module}/deploy/jellyfin.nomad.hcl")

  purge_on_destroy = true

  # hcl2 {
  #   vars = {
  #     qbittorrent_conf = data.local_file.qbittorrent_conf.content
  #   }
  # }
}
