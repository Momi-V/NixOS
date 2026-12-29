{ config, lib, pkgs, ... }:

{
  nix.settings.system-features = [ "gccarch-x86-64-v3" "gccarch-x86-64-v2" "gccarch-x86-64" ];

  networking.hostName = "lxc-builder";

  # Set your time zone.
  time.timeZone = "Europe/Berlin";

  # General user environment
  environment.variables = {
    NIXPKGS_ALLOW_UNFREE = 1;
  };
  environment.shellAliases = {
    nixconf = "sudo nano /etc/nixos/configuration.nix";
    nhs = "nh os switch -R";
    nhb = "nh os boot -R --install-bootloader";
    xfind = "find -xdev -iname";
    uptime = "${pkgs.procps}/bin/uptime";
  };

  # Nix internal Options
  nix.settings = {
    # Nix Experimental
    experimental-features = [ "nix-command" "flakes" ];
    # Protect Bootstrap
    keep-outputs = true;
    keep-derivations = true;
    # Nix Limit parallel build
    max-jobs = 4;
    cores = 32;
  };

  # Allow unfree Software
  nixpkgs.config.allowUnfree = true;

  # Pretty Builds
  programs.nh.enable = true;

  # Enable cron service
  services.cron = {
    enable = true;
    systemCronJobs = [
      "@reboot root . /etc/profile; umount -l /proc/sys; umount -l /proc/meminfo"
    ];
  };

  environment.systemPackages = with pkgs; [
    vim nano # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget curl
    htop btop
    git screen tmux
  ];

  # FHS compatibility
  #services.envfs.enable = true;
  #programs.nix-ld.enable = true;

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;

  # Nix stuff
  system.autoUpgrade = {
    enable = true;
    dates = "weekly";
    persistent = true;
    allowReboot = false;
    upgrade = false;
    operation = "boot";
    flake = "path:$(readlink -f /etc/nixos)";
  };

  nix.optimise = {
    automatic = true;
    dates = [ "weekly" ];
    persistent = true;
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    persistent = true;
    options = "--delete-older-than 30d";
  };

  # Serve Nix Cache
  services.nix-serve = {
    enable = true;
    package = pkgs.nix-serve-ng;
    secretKeyFile = "/var/cache-priv-key.pem";
  };
  services.nginx = {
    enable = true;
    recommendedProxySettings = true;
    virtualHosts = {
      "lxc-builder.lan" = {
        locations."/".proxyPass = "http://${config.services.nix-serve.bindAddress}:${toString config.services.nix-serve.port}";
      };
    };
  };

  system.stateVersion = "25.05";
}
