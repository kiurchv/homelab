# Self-hosted GitHub Actions runner (arm64) for one repository.
#
# Runs on the OCI node (node pool "oci"). One runner at a time: the node has
# 2 OCPU. The task loops: it asks GitHub
# for a just-in-time (JIT) runner config, runs exactly one job with it, wipes
# the work directory and starts over. JIT runners are ephemeral by design, so
# no job sees another job's checkout, and no long-lived registration token
# sits on disk.
#
# The runner process runs as the `runner` user (created by cloud-init) with
# passwordless sudo, like GitHub-hosted runners, because CI jobs use sudo.
# ~runner/.cargo and ~runner/.rustup persist between jobs, so toolchains are
# installed once.
#
# Deployed by Terraform (../job.tf), together with the token in the Nomad
# Variable nomad/jobs/github-runner in namespace ci.
#
# The token is a fine-grained personal access token for that repository
# only, with repository permission "Administration: Read and write" (needed
# by POST /repos/{owner}/{repo}/actions/runners/generate-jitconfig).
#
# Workflows pick this runner with: runs-on: [self-hosted, oci-a1]

variable "runner_script" {
  description = "Contents of runner-loop.sh"
  type        = string
}

variable "repo" {
  description = "Repository the runner serves, as owner/name"
  type        = string
}

variable "labels" {
  description = "Comma-separated runner labels"
  type        = string
  default     = "oci-a1"
}

variable "runner_version" {
  type    = string
  default = "2.339.0"
}

variable "runner_sha256" {
  description = "sha256 of actions-runner-linux-arm64-<runner_version>.tar.gz"
  type        = string
  default     = "e129f0ffb318df105d5bfe077981e1e064fda500be5e9f115574f490d0e21429"
}

job "github-runner" {
  namespace   = "ci"
  node_pool   = "oci"
  datacenters = ["oci"]
  type        = "service"

  group "runner" {
    count = 1

    restart {
      attempts = 10
      interval = "30m"
      delay    = "15s"
      mode     = "delay"
    }

    task "runner" {
      # raw_exec: jobs need the host kernel (modprobe sctp, XDP programs)
      # and the host Docker daemon, which a container would hide.
      driver = "raw_exec"

      config {
        command = "/bin/bash"
        args    = ["${NOMAD_TASK_DIR}/runner-loop.sh"]
      }

      env {
        RUNNER_REPO    = var.repo
        RUNNER_LABELS  = var.labels
        RUNNER_VERSION = var.runner_version
        RUNNER_SHA256  = var.runner_sha256
        RUNNER_HOME    = "/home/runner/actions-runner"
      }

      template {
        destination = "secrets/github.env"
        env         = true
        data        = <<-EOT
          {{ with nomadVar "nomad/jobs/github-runner" }}GITHUB_TOKEN={{ .token }}{{ end }}
        EOT
      }

      # The loop script ships inside the job as a variable. The odd
      # delimiters make the template engine copy it verbatim.
      template {
        destination     = "local/runner-loop.sh"
        perms           = "0755"
        left_delimiter  = "[[["
        right_delimiter = "]]]"
        data            = var.runner_script
      }

      # Nomad sends SIGINT and waits; a job in progress is cut off.
      kill_signal  = "SIGINT"
      kill_timeout = "30s"

      resources {
        # MHz; the node fingerprints about 2 x 3000 MHz.
        cpu = 5000
        # Reserved for scheduling; raw_exec does not cap it. Leaves room for
        # the keepalive job and demo deployments.
        memory = 7168
      }
    }
  }
}
