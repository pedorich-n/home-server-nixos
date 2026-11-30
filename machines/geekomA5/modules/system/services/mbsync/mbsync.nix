{
  config,
  systemdLib,
  storageLib,
  ...
}:
{
  custom.services.mbsync = {
    enable = true;

    timerConfig = {
      OnCalendar = "*-*-* *:00,15,30,45:00"; # Every 15 minutes
      Persistent = true;
    };

    expungeNearTimer = {
      OnCalendar = "Sun *-*-* 04:05:00"; # Every Sunday 04:05
      Persistent = true;
    };

    configFile = config.sops.templates."mbsyncrc".path;
    localMailboxes = [ (storageLib.storePath "mail/archive") ];
    verbose = true;
  };

  systemd.services = {
    mbsync.unitConfig = systemdLib.writableMountConditions [ storageLib.store ];
    mbsync-expunge.unitConfig = systemdLib.writableMountConditions [ storageLib.store ];
  };
}
