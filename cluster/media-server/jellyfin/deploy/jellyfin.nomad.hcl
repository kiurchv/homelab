job "jellyfin" {
  namespace = "media-server"

  group "jellyfin" {
    network {
      mode = "bridge"

      port "http" {
        to = 8096
      }
    }

    service {
      provider = "nomad"
      name     = "jellyfin"
      port     = "http"

      check {
        type     = "http"
        path     = "/health"
        interval = "10s"
        timeout  = "3s"
      }

      tags = [
        "traefik.enable=true",
        "traefik.http.routers.jellyfin.rule=Host(`jellyfin.internal`)"
      ]
    }

    volume "media-shared" {
      type            = "csi"
      source          = "media-shared"
      access_mode     = "multi-node-multi-writer"
      attachment_mode = "file-system"
    }

    volume "jellyfin-config" {
      type            = "csi"
      source          = "jellyfin-config"
      access_mode     = "single-node-writer"
      attachment_mode = "file-system"
    }

    task "jellyfin" {
      driver = "podman"

      config {
        image = "lscr.io/linuxserver/jellyfin:10.11.6ubu2404-ls19"
        ports = ["http"]
      }

      resources {
        cpu    = 400
        memory = 1024
      }

      volume_mount {
        volume      = "media-shared"
        destination = "/media"
        read_only   = true
      }

      volume_mount {
        volume      = "jellyfin-config"
        destination = "/config"
      }

      env {
        TZ   = "Europe/Kyiv"
        PUID = "0"
        PGID = "0"
      }
    }
  }
}
