data "local_file" "client_info_yaml" {
  depends_on = [resource.nomad_variable.synology-csi]
  filename   = "${path.module}/config/client-info.yaml"
}
