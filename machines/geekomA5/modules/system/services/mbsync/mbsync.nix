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

  hasTrashMirror = lib.any (account: account.trash) (lib.attrValues config.custom.mail.mbsyncAccounts);

  prelude = ''
    # mbsync requires the MaildirStore root of every channel to exist.
    for email in $ACCOUNTS; do
      mkdir -p "${archiveDir}/$email" "${trashDir}/$email"
    done

    # Network glitches make mbsync fail the whole run.
    # Retry a couple of times so transient errors don't surface as a failed unit.
    mbsync_retry() {
      attempt=1
      attempts=3
      delay=60

      while ! mbsync --config "''${CREDENTIALS_DIRECTORY}/config" --verbose "$@"; do
        if [ "$attempt" -ge "$attempts" ]; then
          echo "mbsync failed after $attempts attempts" >&2
          return 1
        fi

        echo "mbsync attempt $attempt/$attempts failed, retrying in ''${delay}s" >&2
        sleep "$delay"
        attempt=$((attempt + 1))
      done
    }
  '';

  commonService = {
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];

    unitConfig = systemdLib.writableMountConditions [ storageLib.store ];

    environment = {
      HOME = "/var/lib/mbsync";
    };

    path = [ pkgs.isync ];

    serviceConfig = {
      Type = "oneshot";
      StateDirectory = "mbsync";
      User = "mbsync";
      Group = "mail";
      UMask = 0007;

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
    };
  };
in
{
  systemd = {
    timers.mbsync = {
      description = "Timer for mbsync";
      wantedBy = [ "timers.target" ];

      timerConfig = {
        OnCalendar = "*-*-* *:00,15,30,45:00"; # Every 15 minutes
        Persistent = true;
      };
    };

    timers.mbsync-prune = {
      description = "Timer for the mbsync Trash expiry";
      wantedBy = [ "timers.target" ];

      timerConfig = {
        OnCalendar = "*-*-* 03:50:00"; # Daily, after the mail backup
        Persistent = true;
      };
    };

    services.mbsync = lib.mkMerge [
      commonService
      {
        description = "Mail synchronization using mbsync";
        conflicts = [ "mbsync-prune.service" ];

        script = prelude + ''
          mbsync_retry --all
        '';
      }
    ];

    services.mbsync-prune = lib.mkMerge [
      commonService
      {
        description = "Expire the Trash mirrors and permanently delete the expired mail on the server";
        after = [ "restic-backups-mail.service" ];
        conflicts = [ "mbsync.service" ];

        script =
          prelude
          + ''
            mbsync_retry --all --noop --expunge-near
          ''
          + lib.optionalString hasTrashMirror ''
            find ${trashDir} \( -path '*/cur/*' -o -path '*/new/*' \) -type f -mtime +30 -delete
            mbsync_retry --push-gone --expunge-far trash
          '';
      }
    ];
  };
}
