# Home lab

## TODO
- [x] Build board image w/ cloud-init provisioning and k3s installed
- [ ] Setup static IP network config via cloud-init / netplan
- [x] Setup *arr stack
- [x] Setup home-assistant

## Setup

Build `home` image on macOS:

```sh
docker run \
  --rm \
  --privileged \
  -v /dev:/dev \
  -v $PWD/packer:/build \
  -e PACKER_CACHE_DIR=/build/.build/cache \
  -e PACKER_PLUGIN_PATH=/build/.build/plugins \
  ghcr.io/solo-io/packer-plugin-arm-image:v0.2.7 build -var-file=./variables/home.pkrvars.hcl .
```

Check cloud-init logs:

```sh
less /var/log/cloud-init-output.log
```

Copy k3s kubeconfig file:

```sh
ssh home@home.local "sudo cat /etc/rancher/k3s/k3s.yaml" > ./k3s.yaml
```
