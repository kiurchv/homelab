#!/bin/sh

# Remount /tmp with exec permission
mount -o remount,exec /tmp

# Make volume1 shared for bind mounts
mount --make-shared /volume1

# Mount overlay-root directories to root filesystem
# This provides persistent storage for /etc and /var
mkdir -p /etc/nix
mount -o bind /volume1/overlay-root/etc/nix /etc/nix

mkdir -p /etc/system-manager
mount -o bind /volume1/overlay-root/etc/system-manager /etc/system-manager

# Mount nix store
mkdir -p /nix
mount -o bind /volume1/nix /nix
