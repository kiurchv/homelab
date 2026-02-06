resource "nomad_job" "cockroachdb" {
  jobspec = file("${path.module}/deploy/cockroachdb.nomad.hcl")

  purge_on_destroy = true
}
