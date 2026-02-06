# Deployment Guide

This guide walks through deploying the homelab infrastructure from scratch.

## Prerequisites

### Required Tools

- Terraform >= 1.10
- 1Password CLI (`op`)
- SSH access to Synology NAS

### Required Credentials

Stored in 1Password vault (configured in `.env.local`):

- **Maryshche** entry with:
  - Username (admin user)
  - Password (admin password)

### Network Requirements

- Synology NAS accessible at 192.168.10.2
- SSH enabled on Synology NAS
- Port 5001 (HTTPS) open for DSM API

## Getting Started

### 1. Clone Repository

```bash
git clone <repository-url>
cd homelab
```

### 2. Configure Environment

Create `.env.local` file:

```bash
ADGUARD_URL=http://172.17.0.2:3000
OP_ACCOUNT=<your-1password-account-id>
OP_VAULT_ID=<your-1password-vault-id>
```

### 3. Initialize Terraform

```bash
terraform init
```

This will:
- Download required providers
- Initialize modules
- Set up the dependency lock file

### 4. Review Plan

```bash
terraform plan
```

Review the planned changes carefully. On first run, you should see:

- Folder creation resources
- File upload resources for:
  - HDD database scripts
  - System-manager configuration
  - Startup scripts
- User creation (storage CSI user)
- Task Scheduler configuration

### 5. Apply Infrastructure

```bash
terraform apply -parallelism=1
```

**Note**: The `-parallelism=1` flag is required due to a concurrency bug in the Synology provider.

The apply will:
1. Create SSH connection to Synology
2. Create directory structure
3. Upload configuration files
4. Create storage user
5. Configure Task Scheduler

### 6. Verify Deployment

#### Check Files on Synology

SSH into the Synology NAS:

```bash
ssh <admin-user>@192.168.10.2
```

Verify directory structure:

```bash
ls -la /volume1/infrastructure/
# Should show:
# - hdd_db/
# - startup-scripts/
# - system-manager/
```

Verify system-manager configuration:

```bash
ls -la /volume1/infrastructure/system-manager/
# Should show:
# - flake.nix
# - modules/
```

#### Check Task Scheduler

1. Log into Synology DSM
2. Open Control Panel > Task Scheduler
3. Verify "Homelab Startup" task exists
4. Check scripts are configured

### 7. Reboot Synology (Optional)

To test the full startup sequence:

```bash
ssh <admin-user>@192.168.10.2 "sudo reboot"
```

After reboot, verify services:

```bash
ssh <admin-user>@192.168.10.2 "systemctl status nomad"
ssh <admin-user>@192.168.10.2 "systemctl status podman"
```

## Deploying Applications

### 1. Deploy Storage CSI Plugin

The Synology CSI plugin must be deployed first to enable persistent volumes.

```bash
# From the repository root
cd cluster/storage/synology-csi
terraform apply
```

Verify the plugin is running:

```bash
nomad job status synology-csi
nomad node status -self | grep -A10 "CSI Controllers"
```

### 2. Deploy Media Server

```bash
cd cluster/media-server
terraform apply
```

This deploys:
- Shared media volume
- Jellyfin media server
- qBittorrent torrent client

Access Jellyfin at: `http://192.168.10.2:8096`

### 3. Deploy Observability Stack

```bash
cd cluster/observability
terraform apply
```

This deploys:
- Grafana dashboards
- Loki log aggregation
- Mimir metrics storage

Access Grafana at: `http://192.168.10.2:3000`

### 4. Deploy Persistence Layer

```bash
cd cluster/persistence
terraform apply
```

This deploys:
- CockroachDB
- PostgreSQL

### 5. Deploy Ingress

```bash
cd cluster/ingress
terraform apply
```

This deploys:
- Traefik reverse proxy
- ExternalDNS for DNS automation

## Common Tasks

### Update System-Manager Configuration

1. Edit configuration files in `infrastructure/platforms/synology/system-manager/`
2. Apply changes:
   ```bash
   terraform apply -target=module.infrastructure.module.maryshche.module.system_manager
   ```
3. SSH into Synology and run system-manager:
   ```bash
   ssh <admin-user>@192.168.10.2
   cd /etc/system-manager
   nix --experimental-features "nix-command flakes" run 'github:numtide/system-manager' -- switch --flake .#default
   ```

### Update Startup Scripts

1. Edit scripts in `infrastructure/platforms/synology/scheduler/scripts/`
2. Apply changes:
   ```bash
   terraform apply -target=module.infrastructure.module.maryshche.module.scheduler
   ```
3. Scripts will run on next reboot, or manually trigger via Task Scheduler

### Update Nomad Job

1. Edit job file in respective `cluster/` subdirectory
2. Apply changes:
   ```bash
   terraform apply
   ```
3. Nomad will perform rolling update automatically

### View Logs

```bash
# Nomad job logs
nomad alloc logs -f <allocation-id>

# System logs on Synology
ssh <admin-user>@192.168.10.2 "journalctl -u nomad -f"
ssh <admin-user>@192.168.10.2 "journalctl -u podman -f"
```

## Troubleshooting

### Infrastructure Issues

**Terraform Init Hangs**

If `terraform init` hangs on "Initializing modules":
```bash
pkill terraform
rm -rf .terraform/modules
terraform get
terraform init
```

**SSH Connection Failed**

Verify SSH access:
```bash
ssh <admin-user>@192.168.10.2 "echo 'SSH works'"
```

Check credentials in 1Password:
```bash
op item get "Maryshche" --vault "<vault-id>"
```

**Synology Provider Errors**

If you see "concurrent map writes" errors, use `-parallelism=1`:
```bash
terraform apply -parallelism=1
```

### Cluster Issues

**Nomad Not Running**

Check service status:
```bash
ssh <admin-user>@192.168.10.2 "systemctl status nomad"
```

Check logs:
```bash
ssh <admin-user>@192.168.10.2 "journalctl -u nomad -n 100"
```

Restart Nomad:
```bash
ssh <admin-user>@192.168.10.2 "sudo systemctl restart nomad"
```

**CSI Plugin Not Working**

Check plugin status:
```bash
nomad plugin status synology-csi-controller
nomad plugin status synology-csi-node
```

Check node fingerprint:
```bash
nomad node status -self | grep -A10 CSI
```

**Container Not Starting**

Check allocation status:
```bash
nomad alloc status <allocation-id>
```

Check allocation logs:
```bash
nomad alloc logs <allocation-id>
```

Check Podman on host:
```bash
ssh <admin-user>@192.168.10.2 "sudo podman ps -a"
ssh <admin-user>@192.168.10.2 "sudo podman logs <container-id>"
```

## Disaster Recovery

### Backup Important Data

Always backup:
1. `.env.local` file (or store in 1Password)
2. Terraform state files (if using local backend)
3. Persistent volume data
4. Configuration files

### Rebuild from Scratch

If you need to completely rebuild:

1. Destroy existing infrastructure:
   ```bash
   terraform destroy -parallelism=1
   ```

2. Clean local state:
   ```bash
   rm -rf .terraform .terraform.lock.hcl terraform.tfstate*
   ```

3. Redeploy following the "Getting Started" section

### Recover Lost Configuration

If configuration files are lost but infrastructure exists:

1. SSH into Synology
2. Copy files from `/volume1/infrastructure/` to local repository
3. Commit to git
4. Import existing resources into Terraform state:
   ```bash
   terraform import <resource_address> <resource_id>
   ```

## Security Best Practices

1. **Never commit secrets** - Always use 1Password or environment variables
2. **Use SSH keys** - Prefer key-based authentication over passwords
3. **Regular updates** - Keep Terraform providers and Nix packages updated
4. **Backup credentials** - Store 1Password vault credentials securely
5. **Network isolation** - Keep infrastructure on private network
6. **Audit access** - Regularly review who has access to infrastructure

## Performance Optimization

### Resource Allocation

Monitor resource usage:
```bash
nomad node status -self
```

Adjust job resources in job specifications as needed.

### Storage Performance

For better storage performance:
- Use SSD cache on Synology
- Enable iSCSI MPIO
- Tune filesystem parameters

### Network Performance

For better network performance:
- Use host networking for high-throughput services
- Enable jumbo frames if supported
- Monitor network saturation

## Next Steps

After successful deployment:

1. Configure monitoring and alerting
2. Set up regular backups
3. Document custom configurations
4. Plan for scaling (additional nodes)
5. Implement CI/CD for application deployments
