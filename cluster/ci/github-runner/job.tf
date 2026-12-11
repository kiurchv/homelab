resource "nomad_job" "github-runner" {
  depends_on = [nomad_variable.github-runner]

  jobspec          = file("${path.module}/deploy/github-runner.nomad.hcl")
  purge_on_destroy = true

  hcl2 {
    vars = {
      runner_script = data.local_file.runner_loop.content
      repo          = var.repo
      labels        = var.labels
    }
  }
}
