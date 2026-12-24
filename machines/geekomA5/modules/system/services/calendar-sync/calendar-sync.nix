{
  config,
  systemdLib,
  ...
}:
{
  systemd.services.calendar-sync.unitConfig = systemdLib.wantsAfter [
    config.systemd.services.radicale.name
  ];

  services.calendar-sync = {
    enable = true;

    configFile = config.sops.templates."calendar-sync/config.toml".path;

    timerConfig = {
      OnCalendar = "*-*-* 04,12,20:00:00";
      RandomizedDelaySec = "30m";
      Persistent = true;
    };
  };
}
