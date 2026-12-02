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

      serviceConfig = {
        Type = "oneshot";
        ExecStart = ''
          ${lib.getExe' pkgs.isync "mbsync"} ${
            lib.concatStringsSep " " (
              [
                "--all"
                "--config"
                "%d/config"
                "--verbose"
              ]
              ++ extraArgs
            )
          }
        '';
        StateDirectory = "mbsync";
        Group = "mail";
        UMask = 0007; # Directories created with 770, files with 660

        LoadCredential = [
          "config:${config.sops.templates."mbsyncrc".path}"
        ];

        # Hardening
        ReadWritePaths = [ archiveDir ];
        NoNewPrivileges = true;
        MemoryDenyWriteExecute = true;
        LockPersonality = true;
        PrivateDevices = true;
        PrivateTmp = true;
        PrivateUsers = true;
        PrivateMounts = true;
        DynamicUser = true;
        ProtectHome = true;
        ProtectSystem = "strict";
        ProtectKernelModules = true;
        ProtectKernelTunables = true;
        ProtectKernelLogs = true;
        ProtectControlGroups = true;
        ProtectClock = true;
        RestrictSUIDSGID = true;
        RestrictNamespaces = true;
        RestrictRealtime = true;
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
        ];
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
