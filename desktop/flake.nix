{
  description = "NixOS configuration for EmberFlake";

  inputs = {
    nixpkgs.url  = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.zst";
    unstable.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
    kwin-type = {
      url = "path:./modules/kwin-type";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, unstable, chaotic, kwin-type }:
    let
      system = "x86_64-linux";

      # Keep old channel-era API: `pkgs.unstable.<pkg>`
      unstable-override = {
        nixpkgs.config.packageOverrides = pkgs: {
          unstable = unstable.legacyPackages.${system};
        };
      };
    in
    {
      nixosConfigurations.EmberFlake = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          ./configuration.nix
          unstable-override
          chaotic.nixosModules.nyx-cache
          chaotic.nixosModules.nyx-overlay
          chaotic.nixosModules.nyx-registry
        ];
        # Expose the `unstable` flake input inside configuration.nix,
        # so import of unstable NixOS modules by path works.
        specialArgs = {
          os-unstable = unstable;
          kwin-type = kwin-type.packages.${system}.default;
        };
      };
    };
}
