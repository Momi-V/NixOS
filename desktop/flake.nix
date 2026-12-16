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
    btrfs-assistant-pr = {
      url = "github:NixOS/nixpkgs/pull/582450/head";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, unstable, chaotic, kwin-type, btrfs-assistant-pr }:
    let
      system = "x86_64-linux";

      # Keep old channel-era API: `pkgs.unstable.<pkg>`
      # Unstable is a separate nixpkgs instance, inherit the main instance config.
      # packageOverrides is dropped to avoid recursion.
      unstable-override = { config, ... }: {
        nixpkgs.config.packageOverrides = pkgs: {
          unstable = import unstable {
            inherit system;
            config = removeAttrs config.nixpkgs.config [ "packageOverrides" ];
          };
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
          btrfs-assistant-pr = btrfs-assistant-pr;
        };
      };
    };
}
