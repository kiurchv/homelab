# WireGuard: how the node reaches the homelab Nomad server. The node is a
# Back To Home (BTH) user of the MikroTik router, so it uses the tunnel that
# already exists for other devices, and no port is opened at home.
#
# The router generates the config. Before it goes to the VM:
# - AllowedIPs is narrowed to wireguard_allowed_ips, so only traffic for the
#   Nomad server enters the tunnel, whatever the BTH user allows;
# - a DNS line is dropped, so the VM keeps OCI's resolver;
# - a keepalive keeps the NAT mapping open, since only the node initiates.
#
# The config holds the node's private key. It ends up in the instance's user
# data and in the state, both of which stay with you.

locals {
  wireguard_config_narrowed = replace(
    replace(var.wireguard_config, "/(?m)^\\s*AllowedIPs\\s*=.*$/", "AllowedIPs = ${join(", ", var.wireguard_allowed_ips)}"),
    "/(?m)^\\s*DNS\\s*=.*\\n?/",
    ""
  )

  wireguard_config = (
    strcontains(local.wireguard_config_narrowed, "PersistentKeepalive")
    ? local.wireguard_config_narrowed
    : replace(local.wireguard_config_narrowed, "[Peer]", "[Peer]\nPersistentKeepalive = 25")
  )
}
