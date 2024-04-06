${yamlencode({
  token-file = "/var/lib/rancher/k3s/server/token"
  prefer-bundled-bin = true
  disable = disable
  disable-helm-controller = true
  node-label = node_labels
})}
