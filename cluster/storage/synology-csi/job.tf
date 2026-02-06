resource "nomad_job" "synology-csi" {
  depends_on = [data.local_file.client_info_yaml]

  jobspec          = file("${path.module}/deploy/synology-csi.nomad.hcl")
  purge_on_destroy = true

  hcl2 {
    vars = {
      client_info_yaml = data.local_file.client_info_yaml.content
    }
  }
}
