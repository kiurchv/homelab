# Volume1 Audit Addendum - Mount Configuration

Date: 2026-02-06

## Mount Issue Discovered

### Problem
The systemd mount units for Nomad and Podman storage were defined by system-manager but **not automatically started**.

### Current Status

**Mount Units Exist:**
```bash
/etc/systemd/system/var-lib-nomad.mount -> symlink to nix store
/etc/systemd/system/var-lib-containers.mount -> symlink to nix store
```

**But Were Inactive Until Manual Start:**
```bash
systemctl start var-lib-nomad.mount
systemctl start var-lib-containers.mount
```

**Now Active:**
```bash
● var-lib-nomad.mount - Nomad Persistent Storage Mount
   Active: active (mounted)
   What: /volume1/var/lib/nomad → /var/lib/nomad

● var-lib-containers.mount - Podman Persistent Storage Mount  
   Active: active (mounted)
   What: /volume1/var/lib/containers → /var/lib/containers
```

## Root Cause

The mount units have `wantedBy = [ "local-fs.target" ]` in the Nix configuration, which should make them start automatically. However, they didn't start because:

1. **Possible Reason 1**: System-manager was run but system wasn't rebooted
2. **Possible Reason 2**: The mounts need `systemctl daemon-reload` after system-manager creates them
3. **Possible Reason 3**: The `local-fs.target` is reached before system-manager runs

## Solution

### Option 1: Add to Startup Script (Recommended)

Update `30-system-manager.sh` to ensure mounts are started:

```bash
#!/bin/sh

# Activate Nix environment
. /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh

# Run system-manager
cd /etc/system-manager
nix --experimental-features "nix-command flakes" run 'github:numtide/system-manager' -- switch --flake .#default --nix-option filter-syscalls false

# Ensure critical mounts are active
systemctl start var-lib-nomad.mount
systemctl start var-lib-containers.mount

# Ensure services are enabled and started
systemctl enable --now nomad.service
systemctl enable --now podman.socket
```

### Option 2: Fix in Nix Configuration

Update the mount configuration to use `Before` instead of `wantedBy`:

```nix
# In nomad.nix
systemd.mounts = [
  {
    description = "Nomad Persistent Storage Mount";
    what = "/volume1/var/lib/nomad";
    where = "/var/lib/nomad";
    type = "none";
    options = "bind";
    wantedBy = [ "local-fs.target" ];
    before = [ "nomad.service" ];  # Add this
  }
];
```

### Option 3: Use RequiresMountsFor

Update the service configuration to explicitly require mounts:

```nix
systemd.services.nomad = {
  description = "Nomad Agent";
  
  unitConfig = {
    RequiresMountsFor = [ "/var/lib/nomad" ];  # Add this
  };
  
  after = [ "var-lib-nomad.mount" ];
  requires = [ "var-lib-nomad.mount" ];
  # ...
};
```

## Recommended Actions

### Immediate (Update Terraform)

1. **Update `30-system-manager.sh`** to explicitly start mounts and services after system-manager runs

2. **Verify** on next reboot that mounts start automatically

### Current Workaround

The mounts are now active and will persist until reboot. On next reboot:
- The startup script will run system-manager
- System-manager will recreate the mount units
- We need to ensure they start automatically

## Implementation

Let me update the startup script now:

**File**: `infrastructure/platforms/synology/scheduler/scripts/30-system-manager.sh`

**New content**:
```bash
#!/bin/sh

# Activate Nix environment
. /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh

# Activate system-manager
cd /etc/system-manager
nix --experimental-features "nix-command flakes" run 'github:numtide/system-manager' -- switch --flake .#default --nix-option filter-syscalls false

# Reload systemd to pick up new/changed units
systemctl daemon-reload

# Start persistent storage mounts
systemctl start var-lib-nomad.mount
systemctl start var-lib-containers.mount

# Enable and start services
systemctl enable --now nomad.service
systemctl enable --now podman.socket

# Wait a moment for services to initialize
sleep 2

# Verify critical services are running
systemctl status nomad.service --no-pager -l
systemctl status podman.socket --no-pager -l
```

## Testing Plan

### After Applying Updated Script

1. **Deploy via Terraform**:
   ```bash
   terraform apply -target=module.infrastructure.module.maryshche.module.scheduler
   ```

2. **Manually test the script**:
   ```bash
   ssh maryshche@192.168.10.2
   sudo /volume1/infrastructure/startup-scripts/30-system-manager.sh
   ```

3. **Verify services**:
   ```bash
   systemctl status var-lib-nomad.mount
   systemctl status var-lib-containers.mount
   systemctl status nomad.service
   systemctl status podman.socket
   ```

4. **Test reboot**:
   ```bash
   sudo reboot
   # Wait for system to come back
   ssh maryshche@192.168.10.2 "systemctl status nomad"
   ```

## Mount Details

### Current Mount Configuration

```bash
# From: mount | grep -E '(nomad|containers)'

/dev/mapper/cryptvol_1 on /var/lib/nomad type btrfs 
  (rw,nodev,relatime,ssd,noacl,synoacl,space_cache=v2,...)

/dev/mapper/cryptvol_1 on /var/lib/containers type btrfs 
  (rw,nodev,relatime,ssd,noacl,synoacl,space_cache=v2,...)
```

**Note**: Both are mounted from the same encrypted volume (`cryptvol_1`), which is the backing store for `/volume1`. The bind mount configuration in system-manager properly handles this.

### Directory Structure

```
/volume1/                      # Encrypted BTRFS volume (cryptvol_1)
├── var/lib/
│   ├── nomad/                # Source for bind mount
│   └── containers/           # Source for bind mount

/var/lib/                      # Root filesystem
├── nomad/                     # Bind mounted from /volume1/var/lib/nomad
└── containers/                # Bind mounted from /volume1/var/lib/containers
```

This is correct! The bind mounts allow:
- Persistent storage on the encrypted volume
- Standard paths for applications (/var/lib/nomad, /var/lib/containers)
- Proper separation from root filesystem

## Conclusion

✅ **Mounts are properly configured** in system-manager
✅ **Mounts are now active** after manual start
🔧 **Need to update startup script** to ensure mounts start on boot
📝 **Need to test** full reboot cycle after script update

### Priority

**HIGH** - The updated startup script should be deployed before relying on automatic startup after reboot.
