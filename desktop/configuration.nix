# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, os-unstable, kwin-type, btrfs-assistant-pr, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      "${btrfs-assistant-pr}/nixos/modules/programs/btrfs-assistant.nix"
      ./modules/snbk-backup.nix
    ];

  # Use the systemd-boot EFI boot loader.
  # boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Lanzaboote
  boot.loader.limine.enable = true;
  boot.loader.limine.secureBoot.enable = true;

  # Use latest Kernel and zSwap
  boot.kernelPackages = pkgs.linuxPackages_cachyos;
  boot.kernelModules = [ "ntsync" ];
  boot.kernelParams = [ "zswap.enabled=1" "zswap.max_pool_percent=50" "zswap.compressor=zstd" "zswap.zpool=zsmalloc" "video=DP-2:e" "drm.edid_firmware=DP-2:edid/edid.bin" ];

  # Inotify limits
  boot.kernel.sysctl = {
    "fs.inotify.max_user_watches" = 262144;
    "fs.inotify.max_user_instances" = 1024;
  };
  # Set higher uLimit
  systemd.settings.Manager.DefaultLimitNOFILE = "65536:262144";
  systemd.user.settings.Manager.DefaultLimitNOFILE = "65536:262144";

  hardware.firmware = [(
    pkgs.runCommand "edid.bin" { } ''
      mkdir -p $out/lib/firmware/edid
      cp ${./modules/edid_32.bin} $out/lib/firmware/edid/edid.bin
    ''
  )];

  # DaVinci Resolve UDEV
  services.udev.extraRules = ''
    ACTION=="add|change", SUBSYSTEM=="usb", ATTR{idVendor}=="096e", MODE="0664", GROUP="users", TAG+="uaccess"
    ACTION=="add|change", SUBSYSTEM=="scsi_disk", ATTRS{product}=="R0", ATTR{provisioning_mode}="unmap"
    ACTION=="add|change", SUBSYSTEM=="powercap", KERNEL=="intel-rapl*", RUN+="${pkgs.coreutils}/bin/chmod a+r /sys/%p/energy_uj"
  '';

  # Use in Kernel NTFS
  services.udisks2 = {
    enable = true;
    settings = {
      "udisks2.conf" = {
        defaults = {
          encryption = "luks2";
          ntfs_driver = "ntfs";
        };
        udisks2 = {
          modules = [
            "*"
          ];
          modules_load_preference = "ondemand";
        };
      };
    };
  };

  # Caps for Mission-Center nethog use
  security.wrappers.nethogs = {
    source = "${pkgs.nethogs}/bin/nethogs";
    owner = "root";
    group = "root";
    capabilities = "cap_net_admin,cap_net_raw,cap_dac_read_search,cap_sys_ptrace+pe";
  };

  ## POWER
  services.power-profiles-daemon.enable = true;
  powerManagement.enable = true;

  # Networking
  networking.hostName = "EmberFlake"; # Define your hostname.
  # Pick only one of the below networking options.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
  networking.networkmanager.enable = true;  # Easiest to use and most distros use this by default.
  networking.interfaces.enp6s0.wakeOnLan.enable = true; # Turn on WoL

  # Bluetooth
  hardware.bluetooth.enable = true; # enables support for Bluetooth
  hardware.bluetooth.powerOnBoot = true; # powers up the default Bluetooth controller on boot

  # Set your time zone.
  time.timeZone = "Europe/Berlin";
  # time.hardwareClockInLocalTime = true; # RTC local time

  # Select internationalisation properties.
  i18n.defaultLocale = "de_DE.UTF-8";
  console = {
    font = "Lat2-Terminus16";
    # keyMap = "de";
    useXkbConfig = true; # use xkb.options in tty.
  };

  # Enable HW Acceleration
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };
  hardware.amdgpu.opencl.enable = true;
  nixpkgs.config.rocmSupport = true;

  # KDE Plasma Desktop
  # services.xserver.enable = true; # optional
  services.displayManager.plasma-login-manager.enable = true;
  services.desktopManager.plasma6.enable = true;
  programs.kdeconnect.enable = true;
  programs.dconf.enable = true;
  programs.kde-pim.enable = false;

  # XDG Portals (Screenshare, etc.)
  xdg.portal = {
    enable = true;
    config = {
      common.default = [ "kde" ];
    };
  };

  # Sunshine for extra Display
  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true;
    openFirewall = false; # Different port used in local config file, manual for now
  };

  # Moonshine for remote Streaming
  services.moonshine = {
    enable = true;
    package = pkgs.unstable.moonshine;
    user = "momi";
    firewallInterfaces = ["enp6s0"];
    settings = {
      name = "EmberFlake (Moonshine)";
      application = [
        {
          title = "Steam";
          boxart = "steam.png";
          command = [
            "/run/current-system/sw/bin/steam"
            "steam://open/bigpicture"
          ];
        }
      ];
    };
  };

  # Configure keymap in X11
  services.xserver.xkb.layout = "de";
  # services.xserver.xkb.options = "eurosign:e,caps:escape";

  # Enable CUPS to print documents.
  services.printing.enable = true;
  services.avahi.enable = true;
  services.avahi.nssmdns4 = true;
  services.system-config-printer.enable = true;

  # Enable sound.
  # services.pulseaudio.enable = true;
  # OR
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    pulse.enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
  };

  # General user environment
  environment.variables = {
    NIXPKGS_ALLOW_UNFREE = 1;
    PROTON_ENABLE_WAYLAND=1;
    PROTON_ENABLE_HDR=1;
  };
  environment.sessionVariables = {
    XCURSOR_PATH = [
      "${config.system.path}/share/icons"
      "$HOME/.icons"
      "$HOME/.local/share/icons"
    ];
    SSH_AUTH_SOCK = "$HOME/.bitwarden-ssh-agent.sock";
  };
  environment.shellAliases = {
    nixconf = "sudo nano /etc/nixos/configuration.nix";
    nhs = "nh os switch";
    nhb = "nh os boot --install-bootloader";
    xfind = "find -xdev -iname";
    uptime = "${pkgs.procps}/bin/uptime";
  };

  # NAS Share mount
  fileSystems."/home/momi/net" = {
    device = "//truenas.lan/net/";
    fsType = "cifs";
    options = [
      "credentials=/home/momi/netsmb.login"
      "uid=1000,gid=100"
      "posix"
      "x-systemd.automount,_netdev,nofail,x-systemd.idle-timeout=60,x-systemd.mount-timeout=15"
    ];
  };

  # Enable Steam and related services
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
    dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
    localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers
    gamescopeSession.enable = true; # Use the gamescope compositor, enables resolution upscaling and stretched aspect ratios
    extraCompatPackages = [ pkgs.proton-ge-bin pkgs.proton-cachyos-bin_edge ]; # Install Proton-GE
  };
  programs.gamescope.enable = true;

  fonts.packages = with pkgs; [
    corefonts  # Times New Roman, Arial, Comic Sans, etc.
    vista-fonts # Calibri, Cambria, Consolas, etc.
  ];

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.momi = {
    isNormalUser = true;
    uid = 1000;
    extraGroups = [ "wheel" "libvirtd" "moonshine" "input" "uinput" "video" "render" ]; # Enable ‘sudo’ for the user.
    packages = with pkgs; [
      unstable.bitwarden-desktop nextcloud-client protonmail-bridge-gui rnote
      chromium firefox jellyfin-desktop spotify vlc
      discord signal-desktop element-desktop
      github-desktop libreoffice thunderbird euro-office-desktopeditors
      blender davinci-resolve-studio moonlight-qt unstable.protonup-qt
      amdgpu_top btop fastfetch screen mission-center krename
      kdePackages.filelight kdePackages.plasma-vault
      kdePackages.kcalc kdePackages.kcharselect kdePackages.skanpage meld
      distroshelf easyeffects
      cemu winetricks mangohud
    ];
  };

  # Nix internal Options
  nix.settings = {
    # Nix Experimental
    experimental-features = [ "nix-command" "flakes" ];
    # Nix Limit parallel build
    max-jobs = 16;
    cores = 16;
    extra-substituters = [
      "http://lxc-builder.lan:5000"
    ];
  };

  # Allow unfree Software
  nixpkgs.config.allowUnfree = true;

  # x64_v3 Fixes
  nixpkgs.overlays = [
    (final: prev: {
      assimp = prev.assimp.overrideAttrs (old: {
        NIX_CFLAGS_COMPILE =
          (old.NIX_CFLAGS_COMPILE or "") + " -ffp-contract=on";
      });

      opencolorio = prev.opencolorio.overrideAttrs (old: {
        NIX_CFLAGS_COMPILE =
          (old.NIX_CFLAGS_COMPILE or "") + " -ffp-contract=on";
      });

      valkey = prev.valkey.overrideAttrs (old: {
        checkPhase = ''
          runHook preCheck

          # disable test "Connect multiple replicas at the same time": even
          # upstream find this test too timing-sensitive
          substituteInPlace tests/integration/replication.tcl \
            --replace-fail 'foreach mdl {no yes} dualchannel {no yes}' 'foreach mdl {} dualchannel {}'

          substituteInPlace tests/support/server.tcl \
            --replace-fail 'exec /usr/bin/env' 'exec env'

          sed -i '/^proc wait_load_handlers_disconnected/{n ; s/wait_for_condition 50 100/wait_for_condition 50 500/; }' \
            tests/support/util.tcl

          CLIENTS="$NIX_BUILD_CORES"
          if (( $CLIENTS > 4)); then
            CLIENTS=4
          fi

          # Skip some more flaky tests.
          # Skip test requiring custom jemalloc (unit/memefficiency).
          ./runtest \
            --no-latency \
            --timeout 2000 \
            --clients "$CLIENTS" \
            --tags -leaks \
            --skipunit unit/memefficiency \
            --skipunit integration/failover \
            --skipunit integration/aof-multi-part \
            --skipunit integration/dual-channel-replication

          runHook postCheck
        '';
      });

      python311 = prev.python311.override {
        packageOverrides = pyFinal: pyPrev: {
          numpy_1 = pyPrev.numpy.overrideAttrs (old: {
            NIX_CFLAGS_COMPILE =
              (old.NIX_CFLAGS_COMPILE or "") + " -ffp-contract=on";
          });
        };
      };
    })
  ];

  # Enable Flatpak
  services.flatpak.enable = true;

  # Virtualization
  programs.virt-manager.enable = true;
  virtualisation.libvirtd.enable = true;
  virtualisation.libvirtd.qemu.swtpm.enable = true;
  virtualisation.spiceUSBRedirection.enable = true;
  virtualisation.docker.enable = true;
  virtualisation.podman.enable = true;

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    nano vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    curl dig wget openssl
    htop cifs-utils distrobox lm_sensors nethogs rar
    git sbctl nh rocmPackages.rocminfo
    gparted-full kdePackages.partitionmanager
    btrfs-progs compsize e2fsprogs exfatprogs ntfsprogs-plus xfsprogs
    wineWow64Packages.stableFull
    hunspell hunspellDicts.de_DE hunspellDicts.en_US-large
    kwin-type wl-clipboard
  ];

  # List services that you want to enable:
  # Btrfs scrub
  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    fileSystems = [ "/" ];
  };

  # Snapper config
  programs.btrfs-assistant = {
    enable = true;
    package = pkgs.callPackage "${btrfs-assistant-pr}/pkgs/by-name/bt/btrfs-assistant/package.nix" {};
  };
  services.snapper.persistentTimer = true;
  services.snapper.configs = {
    home = {
      SUBVOLUME = "/home";
      ALLOW_USERS = [ "momi" ];
      TIMELINE_CREATE = true;
      TIMELINE_CLEANUP = true;
      TIMELINE_LIMIT_HOURLY = 37;
      TIMELINE_LIMIT_DAILY = 9;
      TIMELINE_LIMIT_WEEKLY = 0;
      TIMELINE_LIMIT_MONTHLY = 0;
      TIMELINE_LIMIT_QUARTERLY = 0;
      TIMELINE_LIMIT_YEARLY = 0;
    };
  };

  # snbk backup
  local.snbkBackup = {
    enable = true;
    image = "/home/momi/net/Backup/btrfs/EmberFlake.btrfs";
    schedule = "Sun *-*-* 04:00:00";

    configs.home = {
      sourcePath = "/home";
    };
  };

  # FHS compatibility
  services.envfs.enable = true;
  programs.nix-ld.enable = true;

  # AppImage
  programs.appimage.enable = true;
  programs.appimage.binfmt = true;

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

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;

  # Open ports in the firewall.
  networking.firewall.allowedTCPPorts = [ 3389 48984 48989 49010 ];
  networking.firewall.allowedUDPPorts = [ 48998 48999 49000 ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "25.05"; # Did you read the comment?
}
