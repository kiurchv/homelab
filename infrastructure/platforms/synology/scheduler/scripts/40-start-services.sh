#!/bin/sh

# Start persistent storage mounts
# These must be active before starting nomad/podman services
systemctl start var-lib-nomad.mount
systemctl start var-lib-containers.mount

# Wait for mounts to be fully active
sleep 2

# Enable and start Podman socket
# This must be active before Nomad starts (Nomad uses Podman driver)
systemctl enable podman.socket 2>/dev/null || true
systemctl start podman.socket

# Wait for Podman socket to be ready
sleep 2

# Enable and start Nomad service
# Nomad requires:
# - Podman socket active
# - /var/lib/nomad mounted
systemctl enable nomad.service 2>/dev/null || true
systemctl start nomad.service

# Wait for Nomad to initialize
sleep 5

# Verify services are running
echo "Checking service status..."
systemctl is-active --quiet var-lib-nomad.mount && echo "✓ Nomad storage mounted" || echo "✗ Nomad storage mount failed"
systemctl is-active --quiet var-lib-containers.mount && echo "✓ Podman storage mounted" || echo "✗ Podman storage mount failed"
systemctl is-active --quiet podman.socket && echo "✓ Podman socket active" || echo "✗ Podman socket failed"
systemctl is-active --quiet nomad.service && echo "✓ Nomad service active" || echo "✗ Nomad service failed"
