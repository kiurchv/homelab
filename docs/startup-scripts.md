# Startup Scripts

This document describes the boot-time startup scripts that configure the Synology NAS.

## Overview

Startup scripts are executed in numerical order by the Synology Task Scheduler at boot time. Each script has a specific responsibility and builds on the previous scripts.

## Execution Order

```
Boot
  ↓
Task Scheduler (Homelab Startup)
  ↓
10-setup-iscsi-initiator.sh
  ↓
20-mount.sh
  ↓
30-system-manager.sh
  ↓
40-start-services.sh
  ↓
System Ready
```

## Scripts

### 10-setup-iscsi-initiator.sh

**Purpose**: Patch iSCSI udev rules for proper device naming

**What it does**:
- Patches `/lib/udev/script/iscsi-add.sh` to create `/dev/disk/by-path` symlinks
- Patches `/lib/udev/script/iscsi-remove.sh` to clean up symlinks
- Starts the `iscsid` service

**Why it's needed**:
Synology's default iSCSI udev rules don't create standard Linux device paths. The Nomad CSI plugin expects devices at `/dev/disk/by-path/ip-{target}:port-iscsi-{iqn}-lun-{lun}`.

**Dependencies**: None

**Output**: 
- Modified udev scripts in `/lib/udev/script/`
- Running `iscsid` service

---

### 20-mount.sh

**Purpose**: Set up bind mounts for Nix and system-manager

**What it does**:
1. Remounts `/tmp` with exec permission (required for Nix builds)
2. Makes `/volume1` a shared mount point (required for systemd mounts)
3. Creates and bind-mounts `/etc/nix` from `/volume1/etc/nix`
4. Creates and bind-mounts `/etc/system-manager` from `/volume1/infrastructure/system-manager`
5. Creates and bind-mounts `/nix` from `/volume1/nix`

**Why it's needed**:
- Nix store must persist across reboots
- System-manager configuration must be in `/etc/system-manager`
- Configuration is managed by Terraform in `/volume1/infrastructure/`

**Dependencies**: 
- `/volume1` must be mounted (automatic)

**Output**:
```
/etc/nix → /volume1/etc/nix
/etc/system-manager → /volume1/infrastructure/system-manager
/nix → /volume1/nix
```

---

### 30-system-manager.sh

**Purpose**: Apply system configuration using Nix and system-manager

**What it does**:
1. Sources Nix environment
2. Runs system-manager to apply configuration from `/etc/system-manager/flake.nix`
3. Reloads systemd to pick up new/changed unit files

**What system-manager installs/configures**:
- Nomad agent (server + client mode)
- Podman container runtime
- CNI network plugins
- Custom iptables wrapper for kernel compatibility
- Systemd units for services and mounts

**Why it's needed**:
Declarative system configuration. All system software and configuration is defined in Nix files, ensuring reproducibility and version control.

**Dependencies**:
- `/nix` mounted
- `/etc/system-manager` mounted
- Nix installed

**Output**:
- Installed packages in Nix store
- Systemd unit files in `/etc/systemd/system/`
- Configuration files in `/etc/containers/`
- No services started yet (that's in next script)

**Duration**: 
- First run: 5-10 minutes (downloads packages)
- Subsequent runs: 1-2 minutes (only updates)

---

### 40-start-services.sh

**Purpose**: Start and enable Nomad and Podman services

**What it does**:
1. Starts storage mount units:
   - `var-lib-nomad.mount` - Mounts `/volume1/var/lib/nomad` to `/var/lib/nomad`
   - `var-lib-containers.mount` - Mounts `/volume1/var/lib/containers` to `/var/lib/containers`

2. Starts Podman socket:
   - `podman.socket` - Enables Podman API

3. Starts Nomad service:
   - `nomad.service` - Starts Nomad agent

4. Verifies all services are running

**Why it's separate from 30-system-manager.sh**:
- Separation of concerns: system-manager configures, this script activates
- Easier troubleshooting: can re-run without rebuilding Nix store
- Better visibility: clear output shows what's starting
- Explicit ordering: ensures mounts → Podman → Nomad dependency chain

**Dependencies**:
- `30-system-manager.sh` must have run successfully
- systemd units must exist

**Output**:
- Active mount units
- Running Podman socket
- Running Nomad service
- Status checks printed to console

**Duration**: ~10 seconds

---

## Script Execution Flow

```
┌────────────────────────────────────────────────┐
│ 10-setup-iscsi-initiator.sh                   │
│ • Patch udev rules                             │
│ • Start iscsid                                 │
└──────────────────┬─────────────────────────────┘
                   ↓
┌────────────────────────────────────────────────┐
│ 20-mount.sh                                    │
│ • Mount /nix                                   │
│ • Mount /etc/system-manager                    │
│ • Mount /etc/nix                               │
└──────────────────┬─────────────────────────────┘
                   ↓
┌────────────────────────────────────────────────┐
│ 30-system-manager.sh                           │
│ • Apply Nix configuration                      │
│ • Create systemd units                         │
│ • Install packages                             │
│ • Reload systemd                               │
└──────────────────┬─────────────────────────────┘
                   ↓
┌────────────────────────────────────────────────┐
│ 40-start-services.sh                           │
│ • Start storage mounts                         │
│ • Start Podman socket                          │
│ • Start Nomad service                          │
│ • Verify services                              │
└────────────────────────────────────────────────┘
```

## Troubleshooting

### Viewing Script Output

Scripts are executed by Task Scheduler. To view output:

1. **Via DSM**:
   - Control Panel → Task Scheduler
   - Select "Homelab Startup"
   - Click "Action" → "View Result"

2. **Via SSH**:
   ```bash
   # View Task Scheduler logs
   sudo cat /var/log/synoschedtask.log | grep "Homelab"
   
   # View systemd journal from boot
   journalctl -b | grep -A50 "synoscheduletask"
   ```

### Running Scripts Manually

```bash
ssh maryshche@192.168.10.2

# Run individual script
sudo /volume1/infrastructure/startup-scripts/30-system-manager.sh

# Run all scripts in order
for script in /volume1/infrastructure/startup-scripts/*.sh; do
  echo "Running $script..."
  sudo "$script"
done
```

### Common Issues

#### Script 20-mount.sh fails
**Symptom**: `/nix` or `/etc/system-manager` not mounted

**Causes**:
- `/volume1` not mounted yet (wait for it)
- Source directories don't exist

**Fix**:
```bash
# Check if volume1 is mounted
mount | grep volume1

# Check if source directories exist
ls -la /volume1/nix
ls -la /volume1/infrastructure/system-manager
```

#### Script 30-system-manager.sh hangs
**Symptom**: Script runs for >30 minutes

**Causes**:
- Downloading large packages
- Network issues
- Nix cache unavailable

**Fix**:
```bash
# Check network
ping cache.nixos.org

# Check disk space
df -h /volume1

# Kill and retry
pkill nix
sudo /volume1/infrastructure/startup-scripts/30-system-manager.sh
```

#### Script 40-start-services.sh fails
**Symptom**: Services don't start

**Causes**:
- Mounts failed to activate
- Systemd units don't exist
- Service configuration errors

**Fix**:
```bash
# Check if units exist
systemctl list-unit-files | grep -E '(nomad|podman|var-lib)'

# Check mount status
systemctl status var-lib-nomad.mount

# Check service logs
journalctl -u nomad.service -n 50
journalctl -u podman.socket -n 50

# Try starting manually
systemctl start var-lib-nomad.mount
systemctl start podman.socket
systemctl start nomad.service
```

## Script Locations

### Source (Terraform)
```
infrastructure/platforms/synology/scheduler/scripts/
├── 10-setup-iscsi-initiator.sh
├── 20-mount.sh
├── 30-system-manager.sh
└── 40-start-services.sh
```

### Deployed (Synology)
```
/volume1/infrastructure/startup-scripts/
├── 10-setup-iscsi-initiator.sh
├── 20-mount.sh
├── 30-system-manager.sh
└── 40-start-services.sh
```

## Modifying Scripts

### Via Terraform (Recommended)

1. Edit script in repository:
   ```bash
   vim infrastructure/platforms/synology/scheduler/scripts/40-start-services.sh
   ```

2. Apply changes:
   ```bash
   terraform apply -target=module.infrastructure.module.maryshche.module.scheduler
   ```

3. Test on Synology:
   ```bash
   ssh maryshche@192.168.10.2
   sudo /volume1/infrastructure/startup-scripts/40-start-services.sh
   ```

4. Reboot to test full sequence:
   ```bash
   sudo reboot
   ```

### Directly on Synology (Testing Only)

```bash
ssh maryshche@192.168.10.2
sudo vim /volume1/infrastructure/startup-scripts/40-start-services.sh
sudo /volume1/infrastructure/startup-scripts/40-start-services.sh
```

**Note**: Changes made directly will be overwritten on next Terraform apply!

## Adding New Scripts

To add a new script (e.g., `50-custom.sh`):

1. Create script:
   ```bash
   touch infrastructure/platforms/synology/scheduler/scripts/50-custom.sh
   chmod +x infrastructure/platforms/synology/scheduler/scripts/50-custom.sh
   ```

2. Write script content:
   ```bash
   #!/bin/sh
   echo "Custom startup task"
   ```

3. Apply with Terraform:
   ```bash
   terraform apply -target=module.infrastructure.module.maryshche.module.scheduler
   ```

4. Script will be automatically included in Task Scheduler

Scripts are discovered automatically via `fileset()` in Terraform.

## Best Practices

1. **Keep scripts idempotent**: Safe to run multiple times
2. **Add error checking**: Check if operations succeed
3. **Log output**: Use `echo` for visibility
4. **Test individually**: Before testing full boot sequence
5. **Use numeric prefixes**: Ensure correct execution order
6. **Keep focused**: One responsibility per script
7. **Document dependencies**: What must run before this script
8. **Handle failures gracefully**: Don't break boot process
