#!/bin/sh

# Activate Nix environment
. /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh

# Activate system-manager
# This installs/updates packages and creates systemd units
cd /etc/system-manager
nix --experimental-features "nix-command flakes" --option accept-flake-config true run 'github:numtide/system-manager' -- switch --flake .#default --nix-option filter-syscalls false

# Reload systemd to pick up new/changed units
systemctl daemon-reload
