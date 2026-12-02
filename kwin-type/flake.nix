{
  description = "kwin-type - autotype text on KDE's KWin Wayland compositor";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        rec {
          kwin-type = pkgs.callPackage ./package.nix { };
          default = kwin-type;
        }
      );

      overlays.default = final: _prev: {
        kwin-type = final.callPackage ./package.nix { };
      };
    };
}
