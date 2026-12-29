{
  config,
  lib,
  storageLib,
  systemdLib,
  utils,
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

  storeMount = {
    path = storageLib.store;
    afterUnit = "${utils.escapeSystemdPath storageLib.store}.mount";
  };

  externalMount = {
    path = storageLib.external;
    afterUnit = "zfs-mount.service";
  };

  mkTmpfilesService =
    mount: extraConfig:
    lib.mkMerge [
      (mkMountTmpfilesService mount)
      extraConfig
    ];

  setupExtra = {
    wantedBy = [ "multi-user.target" ];
  };

  resetupExtra = {
    requiredBy = [ "sysinit-reactivation.target" ];
    before = [ "sysinit-reactivation.target" ];
    restartTriggers = [ config.environment.etc."tmpfiles.d".source ];
  };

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

    systemd-tmpfiles-setup-store = mkTmpfilesService storeMount setupExtra;
    systemd-tmpfiles-setup-external = mkTmpfilesService externalMount setupExtra;
    systemd-tmpfiles-resetup-store = mkTmpfilesService storeMount resetupExtra;
    systemd-tmpfiles-resetup-external = mkTmpfilesService externalMount resetupExtra;
  };
}
