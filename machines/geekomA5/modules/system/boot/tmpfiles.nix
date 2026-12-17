{
  config,
  lib,
  storageLib,
  systemdLib,
  ...
}:
let
  mkMountTmpfilesService =
    {
      path,
      afterUnit,
    }:
    {
      description = "Create Files and Directories in ${path}";
      after = [
        afterUnit
        "systemd-journald.service"
        "systemd-sysusers.service"
      ];
      before = [ "shutdown.target" ];
      conflicts = [ "shutdown.target" ];
      unitConfig = lib.mkMerge [
        (systemdLib.writableMountConditions [ path ])
        {
          DefaultDependencies = false;
        }
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        TimeoutStartSec = "2min";
        ExecStart = "systemd-tmpfiles --create --remove --prefix=${path}";
        SuccessExitStatus = "DATAERR CANTCREAT";
      };
    };

  storeAfter = "mnt-store.mount";
  externalAfter = "zfs-mount.service";

  tmpfilesExcludes = lib.concatMapStringsSep " " (path: "--exclude-prefix=${path}") [
    "/dev"
    storageLib.store
    storageLib.external
  ];
in
{
  systemd.services = {
    systemd-tmpfiles-setup.serviceConfig = {
      ExecStart = [
        ""
        "systemd-tmpfiles --create --remove --boot ${tmpfilesExcludes}"
      ];
      TimeoutStartSec = "2min";
    };

    systemd-tmpfiles-resetup.serviceConfig = {
      ExecStart = [
        ""
        "systemd-tmpfiles --create --remove ${tmpfilesExcludes}"
      ];
      TimeoutStartSec = "2min";
    };

    systemd-tmpfiles-setup-store = lib.mkMerge [
      (mkMountTmpfilesService {
        path = storageLib.store;
        afterUnit = storeAfter;
      })
      {
        wantedBy = [ "multi-user.target" ];
      }
    ];

    systemd-tmpfiles-setup-external = lib.mkMerge [
      (mkMountTmpfilesService {
        path = storageLib.external;
        afterUnit = externalAfter;
      })
      {
        wantedBy = [ "multi-user.target" ];
      }
    ];

    systemd-tmpfiles-resetup-store = lib.mkMerge [
      (mkMountTmpfilesService {
        path = storageLib.store;
        afterUnit = storeAfter;
      })
      {
        requiredBy = [ "sysinit-reactivation.target" ];
        before = [ "sysinit-reactivation.target" ];
        restartTriggers = [ config.environment.etc."tmpfiles.d".source ];
      }
    ];

    systemd-tmpfiles-resetup-external = lib.mkMerge [
      (mkMountTmpfilesService {
        path = storageLib.external;
        afterUnit = externalAfter;
      })
      {
        requiredBy = [ "sysinit-reactivation.target" ];
        before = [ "sysinit-reactivation.target" ];
        restartTriggers = [ config.environment.etc."tmpfiles.d".source ];
      }
    ];
  };
}
