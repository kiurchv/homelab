# GitHub Actions runner variables

variable "repo" {
  description = "Repository the runner serves, as owner/name"
  type        = string
}

variable "token" {
  description = "Fine-grained PAT for that repository only, with \"Administration: Read and write\""
  type        = string
  sensitive   = true
}

variable "labels" {
  description = "Comma-separated runner labels; workflows use runs-on: [self-hosted, <label>]"
  type        = string
  default     = "oci-a1"
}

resource "nomad_variable" "github-runner" {
  path      = "nomad/jobs/github-runner"
  namespace = "ci"

  items = {
    token = var.token
  }
}
