job "cockroachdb" {
  namespace = "persistence"
  # type      = "system"

  group "cockroachdb" {
    network {
      mode = "bridge"

      port "grpc" {
        to = 26257
      }

      port "http" {
        to = 8080
      }

      port "sql" {
        to = 26357
      }
    }

    service {
      provider = "nomad"
      name     = "cockroachdb-grpc"
      port     = "grpc"
    }

    service {
      provider = "nomad"
      name     = "cockroachdb-http"
      port     = "http"

      check {
        type     = "http"
        path     = "/health"
        interval = "10s"
        timeout  = "2s"
      }
    }

    service {
      provider = "nomad"
      name     = "cockroachdb-sql"
      port     = "sql"
    }

    volume "cockroach-data" {
      type            = "csi"
      source          = "cockroach-data"
      access_mode     = "single-node-writer"
      attachment_mode = "file-system"
    }

    task "cockroachdb" {
      driver = "podman"

      config {
        image = "docker.io/cockroachdb/cockroach:v25.3.2"
        args = [
          "start",
          "--cache=25%",
          "--max-sql-memory=25%",
          "--insecure",
          "--listen-addr=${NOMAD_ALLOC_ADDR_grpc}",
          "--http-addr=${NOMAD_ALLOC_ADDR_http}",
          "--sql-addr=${NOMAD_ALLOC_ADDR_sql}",
          "--join=${NOMAD_ALLOC_ADDR_grpc}",
          "--store=/cockroach/cockroach-data",
          "--logtostderr=INFO"
        ]
        ports = ["grpc", "http", "sql"]
      }

      resources {
        cpu    = 400
        memory = 512
      }

      volume_mount {
        volume           = "cockroach-data"
        destination      = "/cockroach/cockroach-data"
      }
    }

    task "init" {
      driver = "podman"

      lifecycle {
        hook = "poststart"
        sidecar = false
      }

      config {
        image = "docker.io/cockroachdb/cockroach:v25.3.2"
        entrypoint = ["/bin/sh", "-c"]
        args = [
          "/cockroach/cockroach init --host=${NOMAD_ALLOC_ADDR_grpc} --insecure || true"
        ]
      }

      resources {
        cpu    = 100
        memory = 256
      }
    }
  }
}
