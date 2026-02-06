{
  description = "System configuration for non-NixOS using nixos-unstable";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    system-manager = {
      url = "github:numtide/system-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, system-manager }: {
	systemConfigs.default = system-manager.lib.makeSystemConfig {
      modules = [
        ./modules/nix-config.nix
        ./modules/nomad.nix
        ./modules/podman.nix
      ];
    };
  };
}
