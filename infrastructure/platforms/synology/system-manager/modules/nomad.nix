{ lib, pkgs, ... }:
let
  # Import our iptables wrapper module
  iptablesWrapperModule = import ./iptables-wrapper.nix { inherit lib pkgs; };

  # Create the iptables wrapper package
  iptablesWrapper = iptablesWrapperModule.options.networking.iptablesWrapper.default;

  # Nomad configuration as HCL
  nomadConfig = pkgs.writeTextFile {
    name = "nomad.hcl";
    text = ''
      data_dir = "/var/lib/nomad"
      disable_update_check = true

      server {
        enabled = true
        bootstrap_expect = 1
      }

      client {
        enabled = true
        no_host_uuid = false
        cni_path = "${pkgs.cni-plugins}/bin"

        host_network "local" {
          interface = "lo"
        }

        # host_network "private" {
        #   interface = "nomad"
        # }

        host_network "public" {
          interface = "eth0"
        }

        options {
          fingerprint.denylist = "env_aws,env_azure,env_digitalocean,env_gce"
        }
      }

      plugin "raw_exec" {
        config {
          enabled = true
        }
      }

      plugin "nomad-driver-podman" {
        config {
          extra_labels = ["job_name", "job_id", "task_group_name", "task_name", "namespace", "node_name", "node_id"]
        }
      }
    '';
  };

in
{
  config = {
    nixpkgs.hostPlatform = "x86_64-linux";
    nixpkgs.config.allowUnfree = true;

    system-manager.allowAnyDistro = true;

    environment.systemPackages = with pkgs; [
      nomad
      nomad-driver-podman
      cni-plugins
      iptables-legacy
    ];

    # Systemd mount unit for persistent nomad storage
    # Mounts from overlay-root which mirrors root filesystem structure
    systemd.mounts = [
      {
        description = "Nomad Persistent Storage Mount";
        what = "/volume1/overlay-root/var/lib/nomad";
        where = "/var/lib/nomad";
        type = "none";
        options = "bind";
        wantedBy = [ "local-fs.target" ];
      }
    ];

    # Systemd service for Nomad
    # Compatible with old systemd version (219)
    systemd.services.nomad = {
      description = "Nomad Agent";
      wants = [ "network-online.target" "podman.socket" ];
      after = [ "network-online.target" "var-lib-nomad.mount" "podman.socket" ];
      requires = [ "var-lib-nomad.mount" ];
      wantedBy = [ "multi-user.target" ];

      serviceConfig = {
        Type = "simple";
        ExecStartPre = "/usr/sbin/modprobe bridge";
        ExecStart = "${pkgs.nomad}/bin/nomad agent -config=${nomadConfig} -plugin-dir=${pkgs.nomad-driver-podman}/bin";
        ExecReload = "${pkgs.coreutils}/bin/kill -HUP $MAINPID";
        KillMode = "process";
        KillSignal = "SIGINT";
        Restart = "on-failure";
        RestartSec = "2";
        # Run as root (no privilege dropping for older systems)
        User = "root";
        Group = "root";
      };

      # Set PATH with iptables wrapper first so CNI plugins use it
      path = [ iptablesWrapper pkgs.iptables-legacy ];
    };

    # Create the necessary data directory for Nomad
    # Both source and target directories need to exist before mount can succeed
    systemd.tmpfiles.rules = [
      "d /volume1/overlay-root/var/lib/nomad 0755 root root"
      "d /var/lib/nomad 0755 root root"
    ];
  };
}
