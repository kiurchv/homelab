resource "nomad_namespace" "ci" {
  name = "ci"
}

# The OCI node registers in this pool (see its cloud-init). Jobs that do not
# ask for it never land there, and CI jobs, which run with root on their
# host, never land on maryshche.
resource "nomad_node_pool" "oci" {
  name        = "oci"
  description = "Oracle Cloud Ampere A1 node (arm64): CI runner, demos"
}
