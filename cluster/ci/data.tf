# Load environment variables from .env.local file
data "dotenv" "config" {
  filename = "${path.root}/.env.local"
}

locals {
  github_runner_repo  = data.dotenv.config.entries["GITHUB_RUNNER_REPO"]
  github_runner_token = data.dotenv.config.entries["GITHUB_RUNNER_TOKEN"]

  # Not needed on a Pay As You Go account.
  oci_keepalive = lookup(data.dotenv.config.entries, "OCI_KEEPALIVE", "true") == "true"
}
