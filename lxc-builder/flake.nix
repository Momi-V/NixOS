{
  description = "NixOS configuration for lxc-builder";

  inputs = {
    nixpkgs.url  = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.zst";
    unstable.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
  };

  outputs = { self, nixpkgs, unstable }:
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
      nixosConfigurations.lxc-builder = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          "${nixpkgs}/nixos/modules/virtualisation/lxc-container.nix"
          ./configuration.nix
          unstable-override
        ];
        # Expose the `unstable` flake input inside configuration.nix,
        # so import of unstable NixOS modules by path works.
        specialArgs = { unstable = unstable; };
      };
    };
}
