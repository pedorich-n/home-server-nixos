{
  config,
  lib,
  pkgs,
  systemdLib,
  storageLib,
  ...
}:
let
  archiveDir = storageLib.storePath "mail/archive";
  trashDir = storageLib.storePath "mail/trash";

  mkService =
    {
      description,
      extraArgs ? [ ],
    }:
    {
      inherit description;

      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];

      unitConfig = systemdLib.writableMountConditions [ storageLib.store ];

      environment = {
        HOME = "/var/lib/mbsync";
      };

      path = [ pkgs.isync ];

      # Network glitches make mbsync fail the whole run.
      # Retry a couple of times so transient errors don't surface as a failed unit.
      script = ''
        set -u

        for email in $ACCOUNTS; do
          mkdir -p "${archiveDir}/$email" "${trashDir}/$email"
        done

        attempts=3
        delay=60
        attempt=1

        while ! mbsync --all --config "''${CREDENTIALS_DIRECTORY}/config" --verbose "$@"; do
          if [ "$attempt" -ge "$attempts" ]; then
            echo "mbsync failed after $attempts attempts" >&2
            exit 1
          fi

          echo "mbsync attempt $attempt/$attempts failed, retrying in ''${delay}s" >&2
          sleep "$delay"
          attempt=$((attempt + 1))
        done
      '';
      scriptArgs = lib.concatStringsSep " " extraArgs;

      serviceConfig = {
        Type = "oneshot";
        StateDirectory = "mbsync";
        Group = "mail";
        UMask = 0007; # Directories created with 770, files with 660

        LoadCredential = [
          "config:${config.sops.templates."mbsync/mbsyncrc".path}"
        ];

        EnvironmentFile = [ config.sops.templates."mbsync/env".path ];

        # Hardening
        ReadWritePaths = [
          archiveDir
          trashDir
        ];
        PrivateMounts = true;
        SystemCallFilter = [ ];
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
        ];
      };

      hardening = {
        enable = true;
        dynamicUser = true;
      };
    };
in
{
  users.groups.mail = { };

  systemd = {
    timers.mbsync = {
      description = "Timer for mbsync";
      wantedBy = [ "timers.target" ];

      timerConfig = {
        OnCalendar = "*-*-* *:00,15,30,45:00"; # Every 15 minutes
        Persistent = true;
      };
    };

    timers.mbsync-expunge = {
      description = "Timer for the deferred mbsync expunge";
      wantedBy = [ "timers.target" ];

      timerConfig = {
        OnCalendar = "Sun *-*-* 04:05:00"; # Every Sunday 04:05
        Persistent = true;
      };
    };

    services.mbsync = mkService {
      description = "Mail synchronization using mbsync";
    };

    services.mbsync-expunge = mkService {
      description = "Permanently remove locally archived mail deleted on the server";
      extraArgs = [
        "--noop"
        "--expunge-near"
      ];
    };
  };
}
