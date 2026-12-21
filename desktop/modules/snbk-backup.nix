{ config, lib, pkgs, ... }:

let
  cfg = config.local.snbkBackup;

  targetPathFor = name: "${cfg.mountPoint}/${name}";

  backupConfigFor = name: c:
    {
      config = name;
      target-mode = "local";
      automatic = false;
      source-path = c.sourcePath;
      target-path = targetPathFor name;
    }
    // lib.optionalAttrs (c.sendCompressedData != null) {
      send-compressed-data = c.sendCompressedData;
    }
    // lib.optionalAttrs (c.sendOptions != []) {
      send-options = c.sendOptions;
    }
    // lib.optionalAttrs (c.receiveOptions != []) {
      receive-options = c.receiveOptions;
    };

  configNames = lib.attrNames cfg.configs;

  targetDirCommands = lib.concatMapStringsSep "\n"
    (name: "${pkgs.coreutils}/bin/install -d -m 0755 ${lib.escapeShellArg (targetPathFor name)}")
    configNames;

  backupScript = pkgs.writeShellScript "snbk-backup" ''
    set -euo pipefail

    img=${lib.escapeShellArg cfg.image}
    mnt=${lib.escapeShellArg cfg.mountPoint}

    cleanup() {
      rc=$?
      set +e
      if ${pkgs.util-linux}/bin/mountpoint -q "$mnt"; then
        ${pkgs.util-linux}/bin/umount "$mnt"
      fi
      exit "$rc"
    }

    if [ ! -f "$img" ]; then
      echo "snbk backup image not found: $img" >&2
      exit 1
    fi

    if ${pkgs.util-linux}/bin/mountpoint -q "$mnt"; then
      echo "snbk mount point is already mounted: $mnt" >&2
      exit 1
    fi

    ${pkgs.coreutils}/bin/mkdir -p "$mnt"
    trap cleanup EXIT

    ${pkgs.util-linux}/bin/mount -t btrfs -o noatime "$img" "$mnt"

    ${targetDirCommands}

    ${lib.concatMapStringsSep "\n" (name: ''
      ${pkgs.snapper}/sbin/snbk --verbose -b ${lib.escapeShellArg name} transfer-and-delete
    '') configNames}

    ${pkgs.util-linux}/bin/fstrim -v "$mnt"
  '';
in
{
  options.local.snbkBackup = {
    enable = lib.mkEnableOption "snbk backups of snapper snapshots into a pre-existing btrfs image";

    image = lib.mkOption {
      type = lib.types.str;
      example = "/mnt/net/Backup/btrfs/AshFlake.btrfs";
      description = ''
        Path to an already existing, already formatted btrfs image file on the
        CIFS/SMB mount. The module never creates, truncates or formats it. If
        the file is missing the backup service fails and logs an error.
      '';
    };

    mountPoint = lib.mkOption {
      type = lib.types.str;
      default = "/run/snbk-backup";
      description = "Temporary mount point for the btrfs image during a backup run.";
    };

    schedule = lib.mkOption {
      type = lib.types.str;
      default = "Sun *-*-* 04:00:00";
      description = "systemd OnCalendar expression for the snbk timer.";
    };

    configs = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule {
        options = {
          sourcePath = lib.mkOption {
            type = lib.types.str;
            example = "/home";
            description = "Snapper config's subvolume path (the JSON source-path).";
          };

          sendCompressedData = lib.mkOption {
            type = lib.types.nullOr lib.types.bool;
            default = null;
            description = "Optional snbk send-compressed-data setting.";
          };

          sendOptions = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "Optional extra btrfs send options (snbk send-options).";
          };

          receiveOptions = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "Optional extra btrfs receive options (snbk receive-options).";
          };
        };
      });
      default = { };
      description = "Snapper configs to back up, keyed by snapper config name.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.configs != { };
        message = "local.snbkBackup.configs must define at least one snapper config.";
      }
    ];

    environment.systemPackages = [ pkgs.snapper pkgs.btrfs-progs ];

    # snbk reads /etc/snapper/backup-configs/<name>.json.
    environment.etc = lib.mapAttrs' (name: c:
      lib.nameValuePair "snapper/backup-configs/${name}.json" {
        text = builtins.toJSON (backupConfigFor name c);
      }) cfg.configs;

    systemd.services.snbk-backup = {
      description = "Send snapper snapshots to an existing btrfs image with snbk";
      wants = [ "network-online.target" ];
      after = [ "network-online.target" "snapperd.service" ];
      requires = [ "snapperd.service" ];
      unitConfig.RequiresMountsFor = [ (builtins.dirOf cfg.image) ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = backupScript;
      };
    };

    systemd.timers.snbk-backup = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = cfg.schedule;
        Persistent = true;
        RandomizedDelaySec = "15m";
      };
    };
  };
}
