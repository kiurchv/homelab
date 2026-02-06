# /volume1 Directory Audit

Date: 2026-02-06

## Current Directory Structure

```
/volume1/
├── @S2S/                      # Synology system (replication)
├── @apparmor_parser...        # Core dump (cleanup candidate)
├── @appconf/                  # Synology app config
├── @appdata/                  # Synology app data
├── @apphome/                  # Synology app home
├── @appshare/                 # Synology app shares
├── @appstore/                 # Synology app store
├── @apptemp/                  # Synology app temp
├── @database/                 # Synology database
├── @docker/                   # Old Docker data (cleanup candidate?)
├── @eaDir/                    # Synology extended attributes
├── @iSCSI/                    # iSCSI target storage
├── @synoconfd/                # Synology config daemon
├── @tmp/                      # Synology temp
├── @userpreference/           # User preferences
├── docker/                    # Docker data (OLD - not used)
├── etc/                       # System configuration
│   ├── nix/                  # Nix daemon config ✓
│   └── system-manager/       # OLD LOCATION (needs migration)
├── homes/                     # User home directories
├── infrastructure/           # Managed by Terraform ✓
│   └── (empty - needs provisioning)
├── nix/                      # Nix store ✓
├── scripts/                  # Custom scripts (audit needed)
└── var/                      # Variable data
    └── lib/                  # Runtime data
        ├── containers/       # Podman storage ✓
        └── nomad/           # Nomad data ✓
```

## Analysis

### ✅ Correctly Provisioned

**Directories that exist and are properly configured:**

1. **`/volume1/nix/`** - Nix store
   - Mounted to `/nix` at boot
   - Managed by system-manager
   - ✅ Keep

2. **`/volume1/etc/nix/`** - Nix daemon configuration
   - Mounted to `/etc/nix` at boot
   - Contains nix.conf
   - ✅ Keep

3. **`/volume1/var/lib/nomad/`** - Nomad data directory
   - Mounted to `/var/lib/nomad` via systemd
   - Managed by system-manager (nomad.nix)
   - ✅ Keep

4. **`/volume1/var/lib/containers/`** - Podman storage
   - Mounted to `/var/lib/containers` via systemd
   - Managed by system-manager (podman.nix)
   - ✅ Keep

### 🚧 Needs Migration/Update

**`/volume1/etc/system-manager/`** ❌ **OLD LOCATION**
- Currently has active configuration
- **Should be**: `/volume1/infrastructure/system-manager/`
- **Action Required**: 
  1. Terraform will provision to new location
  2. Update mount script to use new location (already done ✅)
  3. After first apply, can safely remove old location
  4. Files to migrate:
     - flake.nix
     - flake.lock
     - modules/ directory

### 📦 Needs Terraform Provisioning

**`/volume1/infrastructure/`** - Currently empty!
- Should contain:
  - `hdd_db/` - HDD database scripts
  - `startup-scripts/` - Boot scripts
  - `system-manager/` - System-manager config (NEW location)
- **Status**: Will be created on first `terraform apply`

### 🧹 Cleanup Candidates

1. **`/volume1/@apparmor_parser...core.gz`**
   - Core dump file from Oct 23
   - Size: 34KB
   - **Action**: Safe to delete

2. **`/volume1/docker/`**
   - Old Docker data (not Podman)
   - Not used by current setup
   - **Action**: Verify contents, then delete if not needed

3. **`/volume1/@docker/`**
   - Old Docker system directory
   - Not used by Podman setup
   - **Action**: Verify contents, then delete if not needed

4. **`/volume1/scripts/`**
   - Custom scripts directory
   - **Action**: Audit contents - may contain useful scripts to migrate to infrastructure/

### ❓ Needs Investigation

**`/volume1/homes/`**
- User home directories
- Size unknown
- **Action**: Check if contains important user data

**`/volume1/@iSCSI/`**
- iSCSI target storage
- Used by Synology CSI plugin
- **Action**: Verify this is where CSI creates LUNs

## Comparison: Current vs. Expected

### What Terraform Will Create

```bash
# From folders.tf provisioner
/volume1/infrastructure/
├── startup-scripts/           # NEW - Boot scripts
├── hdd_db/                    # NEW - HDD database
│   └── bin/                   # NEW - Tools
└── system-manager/            # NEW - System config
    └── modules/               # NEW - Nix modules
```

### What Already Exists (Outside Terraform)

```bash
/volume1/
├── nix/                       # Nix store (manual install)
├── etc/
│   ├── nix/                  # Nix config (system-manager managed)
│   └── system-manager/       # OLD location (manual)
└── var/lib/
    ├── nomad/                # Runtime data (systemd mount)
    └── containers/           # Runtime data (systemd mount)
```

## Migration Plan

### Phase 1: Terraform Provisioning (First Apply)

```bash
cd /Users/kiurchv/Projects/personal/homelab
terraform apply -parallelism=1
```

Will create:
- `/volume1/infrastructure/startup-scripts/`
- `/volume1/infrastructure/hdd_db/bin/`
- `/volume1/infrastructure/system-manager/modules/`
- Upload all configuration files

### Phase 2: Verify New Configuration

After reboot, verify:

```bash
# Check new system-manager location
ssh maryshche@192.168.10.2 "ls -la /etc/system-manager"
# Should be mounted from /volume1/infrastructure/system-manager

# Check it's working
ssh maryshche@192.168.10.2 "systemctl status nomad"
```

### Phase 3: Clean Up Old Location

Once verified working:

```bash
ssh maryshche@192.168.10.2
sudo rm -rf /volume1/etc/system-manager
```

### Phase 4: Optional Cleanup

```bash
# Remove core dump
sudo rm /volume1/@apparmor_parser.synology_v1000nk_ds1525+.72806.core.gz

# Check and potentially remove old Docker
ls -la /volume1/docker/
ls -la /volume1/@docker/
# If empty or unused:
sudo rm -rf /volume1/docker
# @docker is a system directory - leave it
```

## Missing Directories Analysis

### Directories We're Creating (Good!)

✅ `/volume1/infrastructure/` - Correct, managed by Terraform
✅ `/volume1/infrastructure/startup-scripts/` - Correct
✅ `/volume1/infrastructure/hdd_db/` - Correct
✅ `/volume1/infrastructure/system-manager/` - Correct, replaces `/volume1/etc/system-manager/`

### Directories We're NOT Creating (Need Review)

None identified. All necessary directories are either:
1. Created by Terraform (infrastructure/)
2. Created by system-manager (var/lib/nomad, var/lib/containers)
3. Already exist from manual setup (nix/, etc/nix/)

## Recommended Actions

### Immediate (Before First Apply)

- [x] Document current state
- [x] Verify mount script updated for new system-manager location
- [x] Backup important data (1Password credentials, etc.)

### During First Apply

- [ ] Run `terraform apply -parallelism=1`
- [ ] Monitor for errors
- [ ] Verify files uploaded to infrastructure/

### After First Apply

- [ ] SSH into Synology
- [ ] Verify infrastructure/ directory structure
- [ ] Check file permissions (755)
- [ ] Verify file contents match repository

### After First Reboot

- [ ] Verify mounts: `/etc/system-manager` points to `/volume1/infrastructure/system-manager`
- [ ] Verify services: `systemctl status nomad podman`
- [ ] Check logs: `journalctl -u nomad -n 50`

### Cleanup

- [ ] Remove `/volume1/etc/system-manager/` (after verified working)
- [ ] Remove core dump file
- [ ] Audit `/volume1/scripts/` for useful scripts
- [ ] Consider removing old docker/ directories if unused

## Disk Space Considerations

### Critical Directories (Monitor)

- `/volume1/nix/` - Can grow large with packages
- `/volume1/var/lib/nomad/` - Grows with allocations
- `/volume1/var/lib/containers/` - Grows with container images
- `/volume1/@iSCSI/` - Grows with CSI volumes

### Recommended Monitoring

```bash
# Check disk usage
df -h /volume1

# Check large directories
du -sh /volume1/* 2>/dev/null | sort -h | tail -10

# Check Nix store size
du -sh /volume1/nix

# Check container storage
du -sh /volume1/var/lib/containers
```

### Cleanup Commands

```bash
# Nix garbage collection
nix-collect-garbage -d

# Podman cleanup
podman system prune -a

# Nomad cleanup (careful!)
nomad system gc
```

## Security Considerations

### Sensitive Directories

- `/volume1/var/lib/nomad/` - Contains allocation data, secrets
- `/volume1/etc/nix/` - Contains Nix configuration
- `/volume1/infrastructure/` - Contains startup scripts, configuration

### Permissions Verification

```bash
# Check infrastructure permissions (should be 755)
ls -la /volume1/infrastructure/

# Check sensitive directories (should be 700 or 755 as needed)
ls -la /volume1/var/lib/
ls -la /volume1/etc/
```

## Conclusion

### Status Summary

✅ **Working Configuration**:
- Nix store properly configured
- Runtime directories exist and mounted
- System-manager active (old location)

🚧 **Migration Needed**:
- system-manager location: `/volume1/etc/` → `/volume1/infrastructure/`
- Mount script: ✅ Already updated

📦 **Provisioning Needed**:
- `/volume1/infrastructure/` directory structure
- All configuration files via Terraform

🧹 **Cleanup Needed**:
- Old system-manager location (after verification)
- Core dump file
- Potentially old Docker directories

### Next Steps

1. ✅ Documentation complete
2. Ready for `terraform apply`
3. Monitor first deployment
4. Verify after reboot
5. Clean up old locations
