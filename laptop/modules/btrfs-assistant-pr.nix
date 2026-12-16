# modules/btrfs-assistant-pr.nix
{ inputs, pkgs, ... }:
{
  imports = [ "${inputs.nixpkgs-btrfs-assistant}/nixos/modules/programs/btrfs-assistant.nix" ];

  programs.btrfs-assistant = {
    enable = true;
    # Build the PR's package.nix against your own nixpkgs, so you don't
    # evaluate a whole second nixpkgs just for one derivation.
    package = pkgs.callPackage
      "${inputs.nixpkgs-btrfs-assistant}/pkgs/by-name/bt/btrfs-assistant/package.nix"
      { };
  };
}
