variable "client_info_yaml" {
  description = "the YAML configuration with connection information for DSM"
  type = string
  default = ""
}

job "synology-csi" {
  namespace = "storage"
  type      = "system"

  group "monolith" {
    task "csi-plugin" {
      driver = "podman"

      config {
        image        = "docker.io/synology/synology-csi:v1.2.0"
        network_mode = "host"
        privileged   = true

        args = [
          "--nodeid=${node.unique.name}",
          "--endpoint=${CSI_ENDPOINT}",
          "--client-info=/secrets/client-info.yaml",
          "--log-level=debug"
        ]

        cap_add = [
          "SYS_ADMIN"
        ]

        volumes = [
          "/:/host"
        ]
      }

      csi_plugin {
        id   = "csi.san.synology.com"
        type = "monolith"
        health_timeout = "180s"
      }

      resources {
        cpu    = 100
        memory = 64
      }

      template {
        data        = var.client_info_yaml
        destination = "secrets/client-info.yaml"
      }
    }
  }
}
