# Task Scheduler tasks - Boot-time event to run startup scripts

# Create a boot-time event that executes all startup scripts in order
resource "synology_core_event" "startup" {
  name   = "Startup ${var.hostname}"
  event  = "bootup"
  user   = "root"
  script = <<-EOT
    #!/bin/sh
    # Execute all startup scripts in numerical order
    for script in /volume1/infrastructure/startup-scripts/*.sh; do
      if [ -f "$script" ] && [ -x "$script" ]; then
        echo "Executing: $script"
        "$script" 2>&1 | logger -t startup-script
      elif [ -f "$script" ]; then
        echo "Executing (via sh): $script"
        sh "$script" 2>&1 | logger -t startup-script
      fi
    done
  EOT

  # Ensure scripts are uploaded before creating the event
  depends_on = [null_resource.startup_scripts]
}
