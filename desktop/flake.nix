{
  description = "NixOS configuration for EmberFlake";

  inputs = {
    nixpkgs.url  = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.zst";
    unstable.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    optiscaler-client.url = "github:Optiscaler-Client/Optiscaler-Client";
    chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
    kwin-type = {
      url = "path:../kwin-type";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, unstable, optiscaler-client, chaotic, kwin-type }:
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
          optiscaler-client = optiscaler-client.packages.${system}.default;
          kwin-type = kwin-type.packages.${system}.default;
        };
      };
    };
}
