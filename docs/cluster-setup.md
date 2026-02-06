# Cluster Setup

This document details the Nomad cluster configuration and application deployment.

## Overview

The cluster layer consists of:
- Nomad orchestration platform
- Application workloads organized by namespace
- Persistent storage via Synology CSI
- Networking via CNI plugins
- Service discovery and load balancing

## Directory Structure

```
cluster/
├── namespaces.tf              # Namespace definitions
├── providers.tf               # Nomad provider config
├── variables.tf               # Infrastructure outputs
├── versions.tf               # Provider versions
│
├── storage/                   # Storage infrastructure
│   ├── namespace.tf
│   ├── jobs.tf
│   └── synology-csi/         # CSI plugin
│       ├── job.tf            # Plugin job definition
│       ├── data.tf           # Client config
│       └── variables.tf
│
├── media-server/             # Media applications
│   ├── namespace.tf
│   ├── jobs.tf
│   ├── media-shared/         # Shared volume
│   │   └── volume.tf
│   ├── jellyfin/             # Media server
│   │   ├── job.tf
│   │   └── data.tf
│   └── qbittorrent/          # Torrent client
│       ├── job.tf
│       ├── data.tf
│       └── config/
│           └── qBittorrent.conf
│
├── persistence/              # Database layer
│   ├── namespace.tf
│   ├── jobs.tf
│   ├── cockroachdb/          # Distributed SQL
│   │   ├── job.tf
│   │   ├── volume.tf
│   │   └── data.tf
│   └── postgres/             # Relational DB
│       ├── job.tf
│       ├── data.tf
│       └── config/
│           └── postgresql.conf
│
├── observability/            # Monitoring stack
│   ├── namespace.tf
│   ├── jobs.tf
│   ├── grafana/              # Dashboards
│   │   ├── job.tf
│   │   ├── data.tf
│   │   └── config/
│   │       ├── grafana.ini
│   │       └── provisioning/
│   ├── loki/                 # Log aggregation
│   │   ├── job.tf
│   │   ├── data.tf
│   │   └── config/
│   │       └── loki.yaml
│   └── mimir/                # Metrics storage
│       ├── job.tf
│       ├── data.tf
│       └── config/
│           └── mimir.yaml
│
└── ingress/                  # Traffic management
    ├── namespace.tf
    ├── jobs.tf
    ├── traefik/              # Reverse proxy
    │   └── job.tf
    └── external-dns/         # DNS automation
        ├── job.tf
        └── variables.tf
```

## Namespaces

Namespaces provide logical isolation between different categories of workloads.

### Defined Namespaces

```hcl
resource "nomad_namespace" "storage" {
  name        = "storage"
  description = "Storage infrastructure and CSI plugins"
}

resource "nomad_namespace" "media-server" {
  name        = "media-server"
  description = "Media server applications"
}

resource "nomad_namespace" "observability" {
  name        = "observability"
  description = "Monitoring and observability stack"
}

resource "nomad_namespace" "persistence" {
  name        = "persistence"
  description = "Database and persistence layer"
}

resource "nomad_namespace" "ingress" {
  name        = "ingress"
  description = "Ingress and traffic management"
}
```

### Namespace Isolation

- **Resource Quotas**: Can be enforced per namespace
- **Network Isolation**: Jobs can communicate via service mesh
- **Access Control**: ACLs can be scoped to namespaces
- **Resource Allocation**: Prioritize critical namespaces

## Storage Layer

### Synology CSI Plugin

**Purpose**: Provides persistent storage for Nomad workloads using Synology NAS.

**Components**:
- **Controller**: Manages volume lifecycle (create, delete, attach, detach)
- **Node**: Handles volume mounting on the node

**Configuration**:
```hcl
job "synology-csi" {
  namespace = "storage"
  type      = "system"  # Runs on all nodes
  
  group "controller" {
    task "plugin" {
      driver = "podman"
      
      config {
        image = "jparklab/synology-csi:v1.1.3"
        args = [
          "--nodeid=${node.unique.name}",
          "--endpoint=unix://csi/csi.sock",
          "--client-info=/etc/synology/client-info.yml",
          "--log-level=info"
        ]
      }
      
      csi_plugin {
        id        = "synology-csi"
        type      = "controller"
        mount_dir = "/csi"
      }
    }
  }
  
  group "node" {
    task "plugin" {
      driver = "podman"
      
      config {
        image = "jparklab/synology-csi:v1.1.3"
        args = [
          "--nodeid=${node.unique.name}",
          "--endpoint=unix://csi/csi.sock",
          "--client-info=/etc/synology/client-info.yml",
          "--log-level=info"
        ]
        privileged = true
      }
      
      csi_plugin {
        id        = "synology-csi"
        type      = "node"
        mount_dir = "/csi"
      }
    }
  }
}
```

**Client Configuration** (stored in Nomad variables):
```yaml
host: https://192.168.10.2:5001
port: 5001
username: csi
password: <generated-by-terraform>
sessionName: synology-csi
httpsVerify: false
```

### Volume Types

**iSCSI Block Storage**:
```hcl
resource "nomad_csi_volume" "cockroach-data" {
  namespace     = "persistence"
  plugin_id     = "synology-csi"
  volume_id     = "cockroach-data"
  name          = "cockroach-data"
  
  capability {
    access_mode     = "single-node-writer"
    attachment_mode = "block-device"
  }
  
  mount_options {
    fs_type = "ext4"
  }
  
  parameters = {
    type     = "iscsi"
    location = "/volume1"
  }
}
```

**NFS Shared Storage**:
```hcl
resource "nomad_csi_volume" "media-shared" {
  namespace     = "media-server"
  plugin_id     = "synology-csi"
  volume_id     = "media-shared"
  name          = "media-shared"
  
  capability {
    access_mode     = "multi-node-multi-writer"
    attachment_mode = "file-system"
  }
  
  parameters = {
    type     = "nfs"
    location = "/volume1"
  }
}
```

## Media Server

### Architecture

```
┌─────────────────────────────────────────┐
│         Media Server Namespace          │
├─────────────────────────────────────────┤
│                                         │
│  ┌──────────────┐    ┌──────────────┐  │
│  │  qBittorrent │───▶│   Jellyfin   │  │
│  │              │    │              │  │
│  └──────┬───────┘    └──────┬───────┘  │
│         │                   │          │
│         └───────┬───────────┘          │
│                 ▼                      │
│         ┌──────────────┐               │
│         │ media-shared │               │
│         │  NFS Volume  │               │
│         └──────────────┘               │
│                                         │
└─────────────────────────────────────────┘
```

### Jellyfin

**Purpose**: Media streaming server

**Configuration**:
```hcl
job "jellyfin" {
  namespace = "media-server"
  
  group "jellyfin" {
    volume "media" {
      type      = "csi"
      source    = "media-shared"
      read_only = false
    }
    
    task "jellyfin" {
      driver = "podman"
      
      config {
        image = "jellyfin/jellyfin:latest"
        ports = ["http"]
      }
      
      volume_mount {
        volume      = "media"
        destination = "/media"
      }
      
      resources {
        cpu    = 2000
        memory = 2048
      }
    }
    
    network {
      port "http" {
        static = 8096
        to     = 8096
      }
    }
  }
}
```

**Access**: `http://<nomad-node>:8096`

### qBittorrent

**Purpose**: Torrent download client

**Configuration**:
```hcl
job "qbittorrent" {
  namespace = "media-server"
  
  group "qbittorrent" {
    volume "media" {
      type      = "csi"
      source    = "media-shared"
      read_only = false
    }
    
    volume "config" {
      type   = "host"
      source = "qbittorrent-config"
    }
    
    task "qbittorrent" {
      driver = "podman"
      
      config {
        image = "linuxserver/qbittorrent:latest"
        ports = ["webui", "torrent"]
      }
      
      volume_mount {
        volume      = "media"
        destination = "/downloads"
      }
      
      volume_mount {
        volume      = "config"
        destination = "/config"
      }
      
      env {
        PUID = "1000"
        PGID = "1000"
        TZ   = "UTC"
      }
    }
    
    network {
      port "webui" {
        static = 8080
        to     = 8080
      }
      port "torrent" {
        static = 6881
        to     = 6881
      }
    }
  }
}
```

**Access**: `http://<nomad-node>:8080`

## Persistence Layer

### CockroachDB

**Purpose**: Distributed SQL database

**Features**:
- Horizontally scalable
- Strongly consistent
- Postgres wire protocol compatible
- Built-in replication

**Configuration**:
```hcl
job "cockroachdb" {
  namespace = "persistence"
  
  group "cockroachdb" {
    volume "data" {
      type   = "csi"
      source = "cockroach-data"
    }
    
    task "cockroachdb" {
      driver = "podman"
      
      config {
        image = "cockroachdb/cockroach:latest"
        args = [
          "start-single-node",
          "--insecure",
          "--store=/cockroach/cockroach-data",
          "--advertise-addr=${NOMAD_IP_sql}:${NOMAD_PORT_sql}"
        ]
        ports = ["sql", "http"]
      }
      
      volume_mount {
        volume      = "data"
        destination = "/cockroach/cockroach-data"
      }
      
      resources {
        cpu    = 1000
        memory = 2048
      }
    }
    
    network {
      port "sql" {
        static = 26257
        to     = 26257
      }
      port "http" {
        static = 8081
        to     = 8080
      }
    }
  }
}
```

**Connection String**: `postgresql://root@<node>:26257/defaultdb?sslmode=disable`

### PostgreSQL

**Purpose**: Traditional relational database

**Configuration**:
```hcl
job "postgres" {
  namespace = "persistence"
  
  group "postgres" {
    volume "data" {
      type   = "csi"
      source = "postgres-data"
    }
    
    task "postgres" {
      driver = "podman"
      
      config {
        image = "postgres:16-alpine"
        ports = ["db"]
      }
      
      template {
        data = <<EOH
POSTGRES_PASSWORD={{ key "postgres/root_password" }}
POSTGRES_DB=defaultdb
EOH
        destination = "secrets/env"
        env         = true
      }
      
      volume_mount {
        volume      = "data"
        destination = "/var/lib/postgresql/data"
      }
      
      resources {
        cpu    = 500
        memory = 1024
      }
    }
    
    network {
      port "db" {
        static = 5432
        to     = 5432
      }
    }
  }
}
```

## Observability Stack

### Architecture

```
┌────────────────────────────────────────────┐
│      Observability Namespace               │
├────────────────────────────────────────────┤
│                                            │
│  ┌──────────┐      ┌──────────┐           │
│  │  Promtail├─────▶│   Loki   │           │
│  └──────────┘      └──────────┘           │
│       │                  ▲                 │
│       │                  │                 │
│       ▼                  │                 │
│  ┌──────────┐      ┌─────┴────┐           │
│  │ Prometheus├────▶│  Mimir   │           │
│  └──────────┘      └──────────┘           │
│       │                  │                 │
│       │                  │                 │
│       └────────┬─────────┘                 │
│                ▼                           │
│          ┌──────────┐                      │
│          │ Grafana  │                      │
│          └──────────┘                      │
│                                            │
└────────────────────────────────────────────┘
```

### Grafana

**Purpose**: Visualization and dashboards

**Features**:
- Pre-configured data sources (Loki, Mimir)
- Dashboard provisioning
- Plugin management

**Data Sources** (auto-configured):
```yaml
apiVersion: 1
datasources:
  - name: Loki
    type: loki
    access: proxy
    url: http://loki.observability.nomad:3100
    
  - name: Mimir
    type: prometheus
    access: proxy
    url: http://mimir.observability.nomad:9009/prometheus
```

**Access**: `http://<node>:3000`

### Loki

**Purpose**: Log aggregation

**Configuration**:
```yaml
auth_enabled: false

server:
  http_listen_port: 3100

common:
  path_prefix: /loki
  storage:
    filesystem:
      chunks_directory: /loki/chunks
      rules_directory: /loki/rules
  replication_factor: 1

schema_config:
  configs:
    - from: 2024-01-01
      store: tsdb
      object_store: filesystem
      schema: v13
      index:
        prefix: index_
        period: 24h
```

### Mimir

**Purpose**: Long-term metrics storage

**Configuration**:
```yaml
target: all
auth_enabled: false

server:
  http_listen_port: 9009
  grpc_listen_port: 9095

common:
  storage:
    backend: filesystem
    filesystem:
      dir: /data/mimir

blocks_storage:
  backend: filesystem
  filesystem:
    dir: /data/mimir/blocks
```

## Ingress Layer

### Traefik

**Purpose**: Reverse proxy and load balancer

**Features**:
- Automatic service discovery via Nomad
- SSL/TLS termination
- HTTP routing
- Middleware (auth, rate limiting, etc.)

**Configuration**:
```hcl
job "traefik" {
  namespace = "ingress"
  type      = "system"
  
  group "traefik" {
    task "traefik" {
      driver = "podman"
      
      config {
        image = "traefik:v3.0"
        args = [
          "--api.dashboard=true",
          "--providers.nomad=true",
          "--providers.nomad.endpoint=http://127.0.0.1:4646",
          "--entrypoints.web.address=:80",
          "--entrypoints.websecure.address=:443"
        ]
        ports = ["http", "https", "admin"]
      }
      
      network {
        port "http" {
          static = 80
          to     = 80
        }
        port "https" {
          static = 443
          to     = 443
        }
        port "admin" {
          static = 8081
          to     = 8080
        }
      }
    }
  }
}
```

### ExternalDNS

**Purpose**: Automatic DNS record management

**Supports**:
- AdGuard Home
- Route53
- Cloudflare
- Other DNS providers

**Configuration**:
```hcl
job "external-dns" {
  namespace = "ingress"
  
  group "external-dns" {
    task "external-dns" {
      driver = "podman"
      
      config {
        image = "k8s.gcr.io/external-dns/external-dns:v0.14.0"
        args = [
          "--source=nomad",
          "--provider=adguard",
          "--adguard-url=${ADGUARD_URL}",
          "--domain-filter=homelab.local",
          "--txt-owner-id=nomad"
        ]
      }
      
      template {
        data = <<EOH
ADGUARD_USERNAME={{ key "adguard/username" }}
ADGUARD_PASSWORD={{ key "adguard/password" }}
EOH
        destination = "secrets/env"
        env         = true
      }
    }
  }
}
```

## Networking

### Network Modes

1. **Host Network**: Direct access to host interfaces
   ```hcl
   network {
     mode = "host"
   }
   ```

2. **Bridge Network**: Isolated bridge with port mapping
   ```hcl
   network {
     mode = "bridge"
     port "http" {
       to = 8080
     }
   }
   ```

3. **Custom Network**: User-defined networks
   ```hcl
   network {
     mode = "cni/mynetwork"
   }
   ```

### Service Discovery

Services are registered in Nomad's catalog:

```hcl
service {
  name = "jellyfin"
  port = "http"
  
  tags = [
    "media",
    "streaming"
  ]
  
  check {
    type     = "http"
    path     = "/health"
    interval = "10s"
    timeout  = "2s"
  }
}
```

Access via DNS: `jellyfin.media-server.nomad`

## Resource Management

### Resource Allocation

```hcl
resources {
  cpu    = 1000  # MHz
  memory = 1024  # MB
  
  device "gpu" {
    count = 1
    
    constraint {
      attribute = "${device.ids}"
      value     = "GPU-1234"
    }
  }
}
```

### Constraints

Place jobs on specific nodes:

```hcl
constraint {
  attribute = "${node.datacenter}"
  value     = "home"
}

constraint {
  attribute = "${attr.cpu.arch}"
  value     = "amd64"
}
```

### Affinities

Prefer certain nodes:

```hcl
affinity {
  attribute = "${node.class}"
  value     = "compute"
  weight    = 50
}
```

## Deployment Strategies

### Rolling Updates

```hcl
update {
  max_parallel     = 1
  health_check     = "checks"
  min_healthy_time = "10s"
  healthy_deadline = "5m"
  auto_revert      = true
}
```

### Canary Deployments

```hcl
update {
  canary       = 1
  auto_promote = false
  auto_revert  = true
}
```

### Blue-Green Deployments

```hcl
update {
  max_parallel = 0
  canary       = 2
}
```

## Monitoring

### Job Status

```bash
nomad job status <job-name>
```

### Allocation Logs

```bash
nomad alloc logs -f <alloc-id>
```

### Resource Usage

```bash
nomad alloc status <alloc-id>
```

### Event Stream

```bash
nomad event stream
```

## Troubleshooting

### Common Issues

**Pod Won't Start**:
1. Check allocation status: `nomad alloc status <id>`
2. Check logs: `nomad alloc logs <id>`
3. Check events: `nomad alloc status <id> | grep Events`

**Volume Mount Failures**:
1. Verify CSI plugin: `nomad plugin status synology-csi`
2. Check volume: `nomad volume status <vol-id>`
3. Verify Synology connectivity

**Network Issues**:
1. Check CNI config: `nomad node status -self`
2. Verify iptables rules: `iptables -L -n`
3. Check Podman network: `podman network ls`
