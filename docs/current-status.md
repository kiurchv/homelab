# Current Status

Last Updated: 2026-02-06

## Implementation Progress

### ✅ Completed

#### Infrastructure Layer

- [x] **Terraform Configuration**
  - Root module structure with provider configuration
  - Module organization (infrastructure, cluster)
  - Provider version management with proper scoping
  - Dependency lock file
  - **Successfully provisioned via Terraform**

- [x] **Synology Platform Module**
  - SSH-based directory provisioning (all files uploaded via SSH)
  - Admin credentials via 1Password
  - Storage user creation with random password
  - Folder structure for infrastructure files
  - `/volume1/overlay-root` structure for persistent configuration
  - **Deployed and operational**

- [x] **HDD Database Module**
  - Synology_HDD_db script deployment
  - Version pinning (v3.6.119)
  - Automatic download of vendor IDs and compatibility tools
  - Startup script generation and deployment
  - **Running at boot**

- [x] **System Manager Module**
  - Nix flake configuration for system-manager
  - Nomad installation and configuration (systemd units created)
  - Podman runtime with cgroups v1 support (socket active)
  - iptables wrapper for CNI compatibility with Synology kernel
  - Configuration file deployment via SSH
  - **Operational with all services running**

- [x] **Scheduler Module**
  - Task Scheduler integration (bootup event created)
  - Startup scripts deployment (all 5 scripts uploaded)
  - iSCSI udev rules patching
  - Mount configuration for overlay-root structure
  - System-manager execution at boot with flake config acceptance
  - Service startup with systemd 219 compatibility
  - **Active and logging to systemd journal**

#### Cluster Layer

- [x] **Namespace Configuration**
  - storage namespace
  - media-server namespace
  - observability namespace
  - persistence namespace
  - ingress namespace (planned)

- [x] **Storage Module**
  - Synology CSI plugin job definition
  - Client configuration via Nomad variables
  - CSI volume definitions for applications

- [x] **Media Server Module**
  - Jellyfin job configuration
  - qBittorrent job with persistent config
  - Shared media volume

- [x] **Persistence Module**
  - CockroachDB job configuration
  - Persistent volume for database
  - PostgreSQL configuration (planned)

- [x] **Observability Module** (Partial)
  - Grafana configuration with provisioning
  - Loki log aggregation setup
  - Mimir metrics storage setup
  - Job definitions (not yet deployed)

### 🚧 In Progress

#### Cluster

- [ ] **CSI Plugin Deployment**
  - Deploy Synology CSI plugin
  - Test volume creation
  - Validate mount points

- [ ] **Application Deployment**
  - Deploy media server stack
  - Deploy observability stack
  - Deploy persistence layer

#### Infrastructure Refinement

- [ ] **Cleanup old directory structure**
  - Remove `/volume1/etc/{nix,system-manager}` (migrated to overlay-root)
  - Remove `/volume1/var/lib/{nomad,containers}` (migrated to overlay-root)
  - Verify all paths reference new overlay-root structure

### 📋 Planned

#### Infrastructure

- [ ] **Multi-Node Support**
  - Add additional Nomad clients
  - Configure server quorum
  - Implement proper service discovery

- [ ] **Backup Configuration**
  - Automated backups for persistent volumes
  - Configuration backup strategy
  - Disaster recovery procedures

#### Cluster

- [ ] **Ingress Configuration**
  - Traefik deployment
  - ExternalDNS for automatic DNS updates
  - SSL/TLS certificate management

- [ ] **Service Mesh** (Optional)
  - Consul integration
  - Service-to-service encryption
  - Advanced traffic management

- [ ] **CI/CD Pipeline**
  - Automated testing
  - Deployment automation
  - Rollback procedures

### 🐛 Known Issues

#### Synology Provider Bug

**Issue**: `create_parents = true` doesn't work reliably in synology provider v0.6.1

**Symptoms**: 
- "Error 408: No such file or directory" when creating files
- Parent directories not created automatically

**Workaround**: 
- Replaced Synology FileStation API entirely with SSH provisioners
- All file uploads now use `remote-exec` with heredocs and sudo
- Implemented across all modules (hdd_db, scheduler, system_manager)

**Status**: Resolved - using SSH-only approach

#### Synology Kernel Limitations

**Issue**: Missing kernel modules on Synology DSM 7.x

**Affected Modules**:
- `xt_comment` - iptables comment extension
- Some modern iptables features

**Workaround**:
- Custom iptables wrapper that strips unsupported flags
- Implemented in `system-manager/modules/iptables-wrapper.nix`

**Status**: Permanent workaround for Synology platform

#### Concurrent Provider Operations

**Issue**: Synology provider v0.6.1 has race condition with concurrent operations

**Symptoms**: `fatal error: concurrent map writes`

**Workaround**: Use `-parallelism=1` flag
```bash
terraform apply -parallelism=1
```

**Status**: Use workaround until provider is updated

## Recent Changes (2026-02-06)

### Added
- `/volume1/overlay-root` directory structure for clean filesystem overlay
- SSH-based file provisioning for all infrastructure components
- systemd 219 compatibility (separate enable/start commands)
- Flake config acceptance in nix commands
- Error suppression for harmless systemctl failures
- Systemd journal logging for all startup scripts

### Changed
- **Completed infrastructure provisioning** - all Terraform resources deployed
- Migrated from Synology FileStation API to SSH-only provisioners
- Updated system-manager location to `/volume1/overlay-root/etc/system-manager`
- Moved storage mounts to `/volume1/overlay-root/var/lib/{nomad,containers}`
- All file operations now use sudo with password from 1Password

### Fixed
- systemctl `--now` incompatibility with systemd 219
- File permission issues with sudo for mv and chmod operations
- System-manager flake configuration warnings
- Idempotent operations with `-f` flag on mv commands
- Provider concurrency issues with `-parallelism=1`

## Next Steps

1. **Immediate** (Ready to Execute)
   - ~~Run terraform apply to provision infrastructure~~ ✅ **COMPLETED**
   - ~~Verify startup scripts execution~~ ✅ **COMPLETED - all services running**
   - Clean up old directory structure (remove pre-migration paths)
   - Deploy Synology CSI plugin to cluster
   - Test CSI volume creation and mounting

2. **Short Term** (This Week)
   - Deploy media server applications (Jellyfin, qBittorrent)
   - Verify persistent volume functionality with real workloads
   - Set up basic monitoring dashboards
   - Document operational procedures

3. **Medium Term** (This Month)
   - Deploy full observability stack (Grafana, Loki, Mimir)
   - Set up ingress and external access (Traefik, ExternalDNS)
   - Configure automated backup procedures
   - Document runbooks and troubleshooting guides

## Metrics

- **Terraform Resources**: ~50+ resources defined
- **Nomad Jobs**: 10+ jobs configured
- **Modules**: 15+ Terraform modules
- **Lines of Configuration**: ~3000+ lines (HCL + Nix)
- **Infrastructure Nodes**: 1 (Synology NAS)
- **Namespaces**: 5 (storage, media-server, observability, persistence, ingress)
