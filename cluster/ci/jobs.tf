module "github-runner" {
  depends_on = [nomad_namespace.ci, nomad_node_pool.oci]
  source     = "./github-runner"

  repo  = local.github_runner_repo
  token = local.github_runner_token
}

module "oci-keepalive" {
  depends_on = [nomad_node_pool.oci]
  count      = local.oci_keepalive ? 1 : 0
  source     = "./keepalive"
}
