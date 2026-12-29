{
  config,
  pkgs,
  ...
}:
{
  sops.templates."calendar-sync/config.toml" = {
    restartUnits = [
      config.systemd.services.calendar-sync.name
    ];

    file = pkgs.writers.writeTOML "calendar-sync-config.toml" {
      caldav = {
        url = "http://127.0.0.1:${config.custom.networking.ports.tcp.radicale.portStr}";
        user = config.sops.placeholder."lldap/users/service_calendar_sync/username";
        password = config.sops.placeholder."lldap/users/service_calendar_sync/password";
      };

      sync = [
        {
          name = "Holidays in Ukraine";
          target = "9ee05758-e1a8-9d08-d9ca-b04c0a95f04b";
          url = "https://calendar.google.com/calendar/ical/en.ukrainian%23holiday%40group.v.calendar.google.com/public/basic.ics";
        }
        {
          name = "Holidays in Japan";
          target = "bcd253a2-bfe6-23fe-3166-64c7d654f5af";
          url = "https://calendar.google.com/calendar/ical/en.japanese%23holiday%40group.v.calendar.google.com/public/basic.ics";
        }
        {
          name = "On-Call shifts";
          target = "39e0d76d-7053-c474-7310-e935082f2ec8";
          # Provider regenerates event UIDs on every request, so events have to be matched by content instead of by UID.
          url = config.sops.placeholder."calendar_sync/calendars/on_call";
          identity = "content";
        }
      ];
    };
  };
}
