# HDD Database sub-module outputs

output "version" {
  description = "Version of Synology_HDD_db deployed"
  value       = var.hdd_db_enabled ? var.hdd_db_version : null
}

output "enabled" {
  description = "Whether HDD database patching is enabled"
  value       = var.hdd_db_enabled
}

locals {
  startup_script = <<-EOT
    #!/bin/sh

    # Synology HDD Database Patcher
    # Executes the syno_hdd_db script to add unsupported drives to DSM compatibility database
    # This runs at boot to ensure compatibility persists after DSM updates

    HDD_DB_DIR="/volume1/infrastructure/hdd_db"
    SCRIPT="$HDD_DB_DIR/syno_hdd_db.sh"

    # Check if script exists
    if [ ! -f "$SCRIPT" ]; then
        echo "HDD DB script not found at $SCRIPT - skipping"
        exit 0
    fi

    # Make scripts executable
    chmod +x "$SCRIPT" 2>/dev/null
    chmod +x "$HDD_DB_DIR/bin/dtc" 2>/dev/null
    chmod +x "$HDD_DB_DIR/bin/dhm_tool" 2>/dev/null

    # Execute the HDD database patch
    # Flags:
    #   -n: Don't prevent DSM updating compatibility databases
    #   -r: Skip memory compatibility check (faster boot)
    echo "Running Synology HDD database patcher..."
    cd "$HDD_DB_DIR" && sh syno_hdd_db.sh -n -r 2>&1 | logger -t hdd-db-patcher

    exit 0
  EOT
}

output "startup_script_content" {
  description = "Content of the startup script for HDD DB patching"
  value       = var.hdd_db_enabled ? local.startup_script : null
}

output "startup_script_filename" {
  description = "Recommended filename for the startup script"
  value       = var.hdd_db_enabled ? "01-patch-hdd-db.sh" : null
}
