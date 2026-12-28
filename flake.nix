{
  description = "Ready-to-deploy NixOS apps for GhostRack";

  inputs = {
    nixos-ghostrack.url = "github:GhostRack-io/nixos-ghostrack";
    nixpkgs.follows = "nixos-ghostrack/nixpkgs";
    radicle-ci = {
      url = "github:GhostRack-io/radicle-ci";
      inputs.nixos-ghostrack.follows = "nixos-ghostrack";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixos-ghostrack,
      radicle-ci,
    }:
    let
      system = "x86_64-linux";
    in
    {
      nixosConfigurations.radicle-node = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          nixos-ghostrack.nixosModules.ghostrack
          { nixpkgs.overlays = [ radicle-ci.overlays.radicle ]; }
          ./radicle-node/configuration.nix
        ];
      };

      checks.${system}.radicle-node = import ./radicle-node/checks.nix {
        inherit (self.nixosConfigurations.radicle-node) config pkgs;
      };
    };
}
