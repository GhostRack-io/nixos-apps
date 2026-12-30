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
      variants = {
        radicle-node = [
          radicle-ci.nixosModules.radicle-node
          ./radicle-node/personal.nix
        ];
        radicle-seed = [
          radicle-ci.nixosModules.radicle-seed-node
          {
            services.ghostrack-radicle-seed-node.enable = true;
            services.radicle.settings.node.alias = "public-seed";
          }
        ];
      };
    in
    {
      nixosConfigurations = builtins.mapAttrs (
        _: modules:
        nixpkgs.lib.nixosSystem {
          inherit system;
          modules = [
            nixos-ghostrack.nixosModules.ghostrack
            ./radicle-node/configuration.nix
          ] ++ modules;
        }
      ) variants;

      checks.${system} = builtins.mapAttrs (
        name: _:
        import ./radicle-node/checks.nix {
          inherit name;
          inherit (self.nixosConfigurations.${name}) config pkgs;
        }
      ) variants;
    };
}
