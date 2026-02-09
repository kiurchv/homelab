module "media-shared" {
  depends_on = [nomad_namespace.media-server]
  source     = "./media-shared"
}

module "jellyfin" {
  depends_on = [nomad_namespace.media-server, module.media-shared]
  source     = "./jellyfin"
}

module "qbittorrent" {
  depends_on = [nomad_namespace.media-server, module.media-shared]
  source     = "./qbittorrent"
}
