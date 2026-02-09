variable "qbittorrent_conf" {
  description = "contents for qBittorrent.conf"
  type = string
  default = ""
}

job "qbittorrent" {
  namespace = "media-server"

  group "qbittorrent" {
    network {
      mode = "bridge"

      port "http" {
        to = 8096
      }
    }

    service {
      provider = "nomad"
      name     = "qbittorrent"
      port     = "http"

      check {
        type     = "http"
        path     = "/"
        interval = "10s"
        timeout  = "3s"
      }

      tags = [
        "external-dns.hostname=qbittorrent.internal",
        "external-dns.target=${attr.unique.network.ip-address}",
        "traefik.enable=true",
        "traefik.http.routers.qbittorrent.rule=Host(`qbittorrent.internal`)"
      ]
    }

    volume "media-shared" {
      type            = "csi"
      source          = "media-shared"
      access_mode     = "multi-node-multi-writer"
      attachment_mode = "file-system"
    }

    volume "qbittorrent-data" {
      type            = "csi"
      source          = "qbittorrent-data"
      access_mode     = "single-node-writer"
      attachment_mode = "file-system"
    }

    task "prep-disk" {
      driver = "podman"

      config {
        image   = "docker.io/library/busybox:latest"
        command = "sh"
        args    = ["-c", "chown -R 65534:65534 /media-shared /config && rm -f /config/qBittorrent/qBittorrent.conf"]
      }

      lifecycle {
        hook = "prestart"
      }

      resources {
        cpu    = 100
        memory = 64
      }

      volume_mount {
        volume      = "media-shared"
        destination = "/media-shared"
      }

      volume_mount {
        volume      = "qbittorrent-data"
        destination = "/config"
      }
    }

    task "qbittorrent" {
      driver = "podman"

      config {
        image      = "ghcr.io/onedr0p/qbittorrent:5.0.4"
        ports      = ["http"]
        userns     = "host"

        volumes    = [
          "local/qBittorrent.conf:/app/qBittorrent.conf"
        ]
      }

      resources {
        cpu    = 200
        memory = 128
      }

      volume_mount {
        volume           = "media-shared"
        destination      = "/media-shared"
      }

      volume_mount {
        volume      = "qbittorrent-data"
        destination = "/config"
      }

      env {
        TZ              = "Europe/Kyiv"
        QBT_WEBUI_PORT  = "${NOMAD_PORT_http}"
      }

      artifact {
        source = "https://github.com/VueTorrent/VueTorrent/releases/download/v2.22.0/vuetorrent.zip"

        options {
          checksum = "sha256:dadc5bb7bc14cc2ba8a2c765924d3f9267730ad45e5afc3bd83461bbfa64bd21"
        }
      }

      template {
        data = var.qbittorrent_conf
        destination = "local/qBittorrent.conf"
        uid         = 65534
        gid         = 65534
      }
    }
  }
}
