# OCI Node (oci-a1)

An Oracle Cloud Always Free Ampere A1 VM that joins the homelab Nomad
cluster as a client, through the MikroTik router's Back To Home (BTH)
WireGuard VPN. It sits in its own node pool, `oci`,
and datacenter, `oci`. Its first job is a self-hosted arm64 GitHub Actions
runner for one private repository; later it will run demo deployments.

## What Gets Created

| Piece | Where | Notes |
|---|---|---|
| Compartment `homelab` | `infrastructure/platforms/oci/identity.tf` | Everything below lives in it |
| Budget with an alert on any actual spend (optional) | `infrastructure/platforms/oci/budget.tf` | Set `OCI_BUDGET_ALERT_EMAIL` |
| VCN, internet gateway, route table, security list, public subnet | `infrastructure/platforms/oci/network.tf` | SSH only from `OCI_ADMIN_CIDRS`; extra ports via `public_ports` |
| WireGuard config for the node, narrowed to maryshche | `infrastructure/platforms/oci/wireguard.tf` | From the router's BTH user |
| `VM.Standard.A1.Flex`, 2 OCPU / 12 GB, 100 GB boot volume, Ubuntu 24.04 arm64 | `infrastructure/platforms/oci/compute.tf` | The whole Always Free A1 allowance |
| First boot: WireGuard tunnel, Docker, pinned Nomad client, `runner` user, SCTP module, host firewall cleanup | `infrastructure/platforms/oci/cloud-init.yaml.tftpl` | Runs once |
| Namespace `ci`, node pool `oci` | `cluster/ci/namespace.tf` | On the homelab cluster |
| Runner token (Nomad Variable) and runner job | `cluster/ci/github-runner/` | Ephemeral JIT runners, one at a time |
| Idle-reclamation guard | `cluster/ci/keepalive/` | On by default; `OCI_KEEPALIVE=false` on Pay As You Go |

Everything goes through the usual root `terraform apply`. The cluster part
needs the node to be registered with Nomad first, so the very first run is
in two steps (see Setup).

## How the Node Reaches the Cluster

```
oci-a1 (Nomad client, pool "oci")
   │  wg0, AllowedIPs = 192.168.10.2/32
   ▼
MikroTik Back To Home ──▶ maryshche:4647 (Nomad server RPC)
```

The client connects to the server; the server never connects back (logs and
`alloc exec` travel over the client's connection). Nomad clients learn
server addresses from the servers themselves, and maryshche advertises its
LAN address, so the node must reach `192.168.10.2` as such, which a BTH user
with LAN access does. Only that address is routed into the tunnel; GitHub,
apt and everything else leave OCI directly.

## Design Decisions

### A client of the homelab cluster, isolated by a node pool

One scheduler for everything, as chosen for this repository. The `oci` node
pool keeps the two worlds apart: jobs without `node_pool = "oci"` never land
on the OCI node, and CI jobs never land on maryshche.

### The existing Back To Home VPN

The router already terminates WireGuard for other devices, so the node is
one more BTH user: no new service, no port forward, and nothing to install
on DSM. The router generates the node's config; Terraform narrows it
(`AllowedIPs`, no `DNS`, a keepalive) and cloud-init installs it.

### Ubuntu 24.04 instead of NixOS / system-manager

Workflows written for `ubuntu-24.04-arm` install packages with `apt-get` and
load kernel modules with `sudo modprobe`. Using the same distribution keeps
them unchanged. cloud-init is enough for a VM that can be rebuilt from
scratch at any time.

### Pinned Nomad client version

A Nomad client must not be newer than its servers. maryshche gets Nomad from
nixos-unstable, so the node's version is set explicitly
(`OCI_NOMAD_VERSION`) to match `nomad version` on maryshche, and the package
is held.

### raw_exec instead of a container for the runner

CI jobs load kernel modules, attach XDP programs and build images with the
host Docker daemon. A container would have to be privileged anyway, which
isolates nothing. The runner process runs as the unprivileged `runner` user;
jobs escalate through `sudo` exactly as on GitHub-hosted runners.

### Ephemeral JIT runners

`runner-loop.sh` asks GitHub for a just-in-time runner config
(`POST /repos/{owner}/{repo}/actions/runners/generate-jitconfig`), runs one
job, wipes `_work` and repeats. No registration token or `.runner` file stays
on disk, and no job sees the previous job's checkout. Toolchains in
`~runner/.rustup` and `~runner/.cargo` persist.

## Security

- **A CI job is root on oci-a1** (it has `sudo`). Assume anything the node
  can reach, a CI job can reach.
- **Restrict the node on the router.** The homelab cluster has no Nomad
  ACLs, so anyone who reaches maryshche's HTTP API (4646) can run jobs there,
  including `raw_exec` as root. The node only needs the server RPC port.
  `AllowedIPs` on the node does not protect anything, since a CI job is root
  there and can rewrite it; the router has to enforce it. With the node's
  BTH address (`client-address` of its BTH user):

  ```routeros
  /ip firewall filter
  add chain=forward in-interface=back-to-home-vpn src-address=192.168.216.N \
      dst-address=192.168.10.2 protocol=tcp dst-port=4647 action=accept \
      comment="oci-a1: Nomad RPC only" place-before=0
  add chain=forward in-interface=back-to-home-vpn src-address=192.168.216.N \
      action=drop comment="oci-a1: nothing else" place-before=1
  add chain=input in-interface=back-to-home-vpn src-address=192.168.216.N \
      action=drop comment="oci-a1: not the router" place-before=0
  ```

  Enabling Nomad ACLs on the cluster is the stronger fix and worth doing
  before the demo holds anything of value.
- The runner serves one private repository, so only collaborators can
  trigger workflows. Do not attach it to a public repository: fork pull
  requests could run arbitrary code as root on the node.
- SSH is open only to `OCI_ADMIN_CIDRS`. Without it, use `nomad alloc exec`
  into a job on the node, or the OCI console.
- The GitHub token is a fine-grained PAT scoped to the target repository
  only, with "Administration: Read and write" and nothing else. Give it an
  expiry and rotate it by changing `.env.local` and applying.
- The node's WireGuard private key ends up in the instance's user data and
  in the state. Both stay with you; if either leaks, remove the BTH user and
  create a new one.

## Oracle Free Tier Pitfalls

- **Limits (since 2026-06-15):** 2 OCPU and 12 GB of A1 in total, 200 GB of
  boot + block volume, 10 TB/month egress. Earlier guides mention 4/24.
- **Home region only:** Always Free A1 is only available in the tenancy's
  home region, which is fixed at sign-up.
- **Out of host capacity:** A1 capacity often runs out. Retry later, or set
  `availability_domain_index` to another AD where the region has several.
  Upgrading to Pay As You Go is widely reported to make capacity easier.
- **Idle reclamation:** Oracle reclaims an Always Free VM when, over 7 days,
  CPU p95 < 20%, network < 20% *and* memory < 20% (memory applies to A1
  only). A runner that waits for jobs is idle by that measure. Either:
  - upgrade the account to Pay As You Go (Always Free resources stay free;
    set `OCI_BUDGET_ALERT_EMAIL` to catch accidental paid usage) and set
    `OCI_KEEPALIVE=false`, or
  - keep the keepalive job, which holds 2.7 GB of RAM at no CPU cost and so
    breaks the memory condition.
- **Host firewall:** Oracle's Ubuntu images ship iptables rules that reject
  all inbound traffic but SSH, plus all forwarded traffic, on top of the
  security list. cloud-init removes those two rules, so the security list is
  the only firewall and opening a demo port is one `public_ports` entry.

## Setup

1. **Oracle API key.** In the console, *My profile → API keys → Add API
   key*: download the private key and note the config preview (tenancy,
   user, fingerprint, region).
2. **Back To Home user on the router.**

   ```routeros
   /ip cloud back-to-home-user add name=oci-a1 allow-lan=yes \
       client-allowed-address=192.168.10.2/32
   /ip cloud back-to-home-user show-client-config [find name=oci-a1]
   ```

   Save the printed config to a file outside the repository, e.g.
   `~/.config/homelab/oci-a1.wg.conf`, and add the firewall rules from
   *Security* with the user's `client-address`.
3. **`.env.local`** (next to the existing entries):

   ```bash
   OCI_TENANCY_OCID=ocid1.tenancy.oc1..xxxx
   OCI_USER_OCID=ocid1.user.oc1..xxxx
   OCI_FINGERPRINT=aa:bb:...
   OCI_PRIVATE_KEY_PATH=~/.oci/oci_api_key.pem
   OCI_REGION=eu-frankfurt-1
   OCI_SSH_PUBLIC_KEY="ssh-ed25519 AAAA... you@host"
   OCI_NOMAD_VERSION=1.10.5                    # = `nomad version` on maryshche
   OCI_WIREGUARD_CONFIG_PATH=~/.config/homelab/oci-a1.wg.conf
   GITHUB_RUNNER_REPO=owner/name
   GITHUB_RUNNER_TOKEN=github_pat_...
   OCI_ADMIN_CIDRS=203.0.113.7/32              # public SSH; optional
   # OCI_BUDGET_ALERT_EMAIL=you@example.com    # optional
   # OCI_KEEPALIVE=false                       # on Pay As You Go
   ```

4. **First apply, in two steps:**

   ```bash
   terraform init -upgrade
   terraform apply -target=module.infrastructure.module.oci_a1
   nomad node status -filter 'NodePool == "oci"'   # wait until it is ready
   terraform apply
   ```

   On "Out of host capacity", retry later or change
   `availability_domain_index`. After the first run, a plain
   `terraform apply` covers everything.
5. **Use it from the workflows:** change the arm64 matrix entries to
   `runner: [self-hosted, oci-a1]`. Self-hosted minutes are not billed.

## Capacity Notes

2 Ampere OCPUs build at roughly the pace of a small GitHub-hosted runner.
What helps:

- one runner at a time (the job reserves almost the whole node);
- persistent toolchains (already the case);
- `actions/cache` still works and does not count against Actions minutes;
- `runner_version` and `runner_sha256` in the job pin the runner; bump both
  together when GitHub requires a newer runner.
