# Synology Platform Module

This module manages Synology NAS infrastructure via the DSM API.

## Prerequisites

### 1. SSH Access

Ensure SSH is enabled on your Synology NAS:
- Control Panel > Terminal & SNMP > Enable SSH service

The module will automatically create the required directory structure via SSH during Terraform provisioning.

### 2. Admin User Permissions

Ensure your admin user has:
- File Station application permissions
- Read/Write access to the infrastructure shared folder

## Known Issues

### Issue #1: Concurrent Map Write Error

**Symptoms**: `fatal error: concurrent map writes` when creating multiple resources in parallel

**Root Cause**: Race condition in provider v0.6.1

**Workaround**: Use the `-parallelism=1` flag:

```bash
terraform apply -parallelism=1
```

## What This Module Manages

- **Storage User**: Creates a CSI user with random password for storage access
- **HDD Database**: Downloads and configures Synology_HDD_db script for drive compatibility  
- **Startup Scripts**: Uploads and configures boot-time scripts via Task Scheduler
