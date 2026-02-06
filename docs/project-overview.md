# Project Overview

## What is This?

This is a complete homelab infrastructure project with declarative provisioning, cluster orchestration, and application deployment. It combines Terraform for infrastructure provisioning, Nomad for workload orchestration, and Nix for system configuration management.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     Homelab Stack                           │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌──────────────────────────────────────────────────────┐  │
│  │           Infrastructure Layer (Terraform)            │  │
│  │  - Synology NAS (maryshche)                          │  │
│  │  - Storage provisioning                              │  │
│  │  - Network configuration                             │  │
│  └──────────────────────────────────────────────────────┘  │
│                          ↓                                  │
│  ┌──────────────────────────────────────────────────────┐  │
│  │      System Configuration (Nix + system-manager)      │  │
│  │  - Nomad installation                                │  │
│  │  - Podman runtime                                    │  │
│  │  - Network plugins (CNI)                             │  │
│  └──────────────────────────────────────────────────────┘  │
│                          ↓                                  │
│  ┌──────────────────────────────────────────────────────┐  │
│  │        Orchestration Layer (Nomad Cluster)            │  │
│  │  - Server + Client mode                              │  │
│  │  - Podman task driver                                │  │
│  │  - Synology CSI plugin                               │  │
│  └──────────────────────────────────────────────────────┘  │
│                          ↓                                  │
│  ┌──────────────────────────────────────────────────────┐  │
│  │          Application Layer (Nomad Jobs)               │  │
│  │  - Media Server (Jellyfin, qBittorrent)             │  │
│  │  - Observability (Grafana, Loki, Mimir)             │  │
│  │  - Persistence (CockroachDB, PostgreSQL)            │  │
│  │  - Ingress (Traefik, ExternalDNS)                   │  │
│  └──────────────────────────────────────────────────────┘  │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

## Key Components

### Infrastructure (Terraform)

- **Synology NAS (maryshche)**: Primary compute and storage node
  - IP: 192.168.10.2
  - Role: Nomad server + client, iSCSI target
  - Storage: Volume-based persistent storage for applications

### System Configuration (Nix)

- **system-manager**: Declarative system configuration for non-NixOS systems
- **Modules**:
  - `nomad.nix`: Nomad agent configuration (server + client mode)
  - `podman.nix`: Container runtime with proper cgroups v1 support
  - `nix-config.nix`: Nix daemon and cache settings
  - `iptables-wrapper.nix`: Kernel compatibility for CNI plugins

### Orchestration (Nomad)

- **Cluster Mode**: Single-node server + client
- **Task Drivers**: 
  - Podman (container workloads)
  - raw_exec (system processes)
- **Storage**: Synology CSI plugin for persistent volumes
- **Networking**: CNI plugins with custom iptables wrapper

### Applications (Nomad Jobs)

Organized into namespaces:

1. **storage**: Infrastructure services
   - Synology CSI plugin
   
2. **media-server**: Media management
   - Jellyfin (media streaming)
   - qBittorrent (torrent client)
   
3. **observability**: Monitoring stack
   - Grafana (dashboards)
   - Loki (log aggregation)
   - Mimir (metrics storage)
   
4. **persistence**: Databases
   - CockroachDB (distributed SQL)
   - PostgreSQL (relational database)
   
5. **ingress**: Traffic management
   - Traefik (reverse proxy)
   - ExternalDNS (DNS management)

## Technology Stack

| Layer | Technology | Purpose |
|-------|-----------|---------|
| Provisioning | Terraform | Infrastructure as code |
| Configuration | Nix + system-manager | Declarative system config |
| Orchestration | Nomad | Container orchestration |
| Runtime | Podman | Container runtime |
| Storage | Synology CSI | Persistent volumes |
| Networking | CNI plugins | Container networking |
| Secrets | 1Password | Credential management |

## Design Goals

1. **Declarative**: Everything defined in code
2. **Reproducible**: Infrastructure can be rebuilt from scratch
3. **Version Controlled**: All configuration in Git
4. **Modular**: Components are loosely coupled
5. **Observable**: Built-in monitoring and logging
6. **Secure**: Secrets managed via 1Password, no hardcoded credentials

## Network Architecture

- **Management Network**: 192.168.10.0/24
  - Synology NAS: 192.168.10.2
- **Container Networks**: 
  - CNI-managed per-job networks
  - Host networking for system services

## Storage Architecture

- **Host Storage**: 
  - `/volume1/var/lib/nomad` - Nomad data
  - `/volume1/var/lib/containers` - Podman storage
  - `/volume1/infrastructure` - Configuration and scripts
  
- **Persistent Volumes**:
  - Managed via Synology CSI plugin
  - iSCSI LUNs for block storage
  - NFS shares for shared storage

## Security Considerations

- **Credential Management**: 1Password for secrets
- **Network Isolation**: Namespace-based network segmentation
- **Container Security**: Podman with proper seccomp/AppArmor profiles
- **Access Control**: SSH key-based authentication
- **No Internet Exposure**: Internal network only (for now)
