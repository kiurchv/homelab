{ lib, pkgs, ... }:
{
  config = {
    nixpkgs.hostPlatform = "x86_64-linux";
    nixpkgs.config.allowUnfree = true;

    system-manager.allowAnyDistro = true;

    environment.systemPackages = with pkgs; [
      podman
      runc
      conmon
      cni-plugins
      slirp4netns
      fuse-overlayfs
    ];

    # Configure podman to use runc and cgroups v1
    environment.etc."containers/containers.conf".text = ''
      [engine]
      cgroup_manager = "cgroupfs"
      events_logger = "file"
      runtime = "runc"

      [engine.runtimes]
      runc = [
        "${pkgs.runc}/bin/runc"
      ]

      [containers]
      # Disable AppArmor - not available/working on this system
      apparmor_profile = ""

      # Disable seccomp globally - not supported on Synology kernel
      seccomp_profile = "unconfined"

      label = false
    '';

    # Podman storage configuration
    environment.etc."containers/storage.conf".text = ''
      [storage]
      driver = "overlay"
      runroot = "/run/containers/storage"
      graphroot = "/var/lib/containers/storage"

      [storage.options]
      mount_program = "${pkgs.fuse-overlayfs}/bin/fuse-overlayfs"
    '';

    # Podman registries configuration
    environment.etc."containers/registries.conf".text = ''
      unqualified-search-registries = ["docker.io"]

      [[registry]]
      location = "docker.io"
    '';

    # Podman policy configuration
    environment.etc."containers/policy.json".text = builtins.toJSON {
      default = [ { type = "insecureAcceptAnything"; } ];
      transports = {
        docker-daemon = {
          "" = [ { type = "insecureAcceptAnything"; } ];
        };
      };
    };

    # Systemd mount unit for persistent container storage
    systemd.mounts = [
      {
        description = "Podman Persistent Storage Mount";
        what = "/volume1/overlay-root/var/lib/containers";
        where = "/var/lib/containers";
        type = "none";
        options = "bind";
        wantedBy = [ "local-fs.target" ];
      }
    ];

    # Systemd socket for podman API
    systemd.sockets.podman = {
      description = "Podman API Socket";
      wantedBy = [ "sockets.target" ];

      socketConfig = {
        ListenStream = "/run/podman/podman.sock";
        SocketMode = "0660";
      };
    };

    # Systemd service for podman
    systemd.services.podman = {
      description = "Podman API Service";
      requires = [ "podman.socket" "var-lib-containers.mount" ];
      after = [ "podman.socket" "var-lib-containers.mount" ];

      serviceConfig = {
        Type = "simple";
        ExecStart = "${pkgs.podman}/bin/podman system service --time=0";
        RuntimeDirectory = "podman";
        User = "root";
        Group = "root";
      };

      environment = {
        PODMAN_IGNORE_CGROUPSV1_WARNING = "1";
      };
    };

    # Create necessary directories
    systemd.tmpfiles.rules = [
      "d /volume1/overlay-root/var/lib/containers 0755 root root"
      "d /var/lib/containers 0755 root root"
      "d /run/containers 0755 root root"
      "d /run/containers/storage 0755 root root"
    ];
  };
}
