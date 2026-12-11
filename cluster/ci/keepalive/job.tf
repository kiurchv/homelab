resource "nomad_job" "oci-keepalive" {
  jobspec          = file("${path.module}/deploy/keepalive.nomad.hcl")
  purge_on_destroy = true
}
