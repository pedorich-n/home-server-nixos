{
  config,
  autheliaLib,
  pkgs,
  ...
}:
let
  mkUserFromSops =
    {
      user,
      extraArgs ? { },
    }:
    {
      id = config.sops.placeholder."lldap/users/${user}/username";
      displayName = config.sops.placeholder."lldap/users/${user}/displayname" or null;
      email = config.sops.placeholder."lldap/users/${user}/email";
      password = config.sops.placeholder."lldap/users/${user}/password";
    }
    // extraArgs;
in
{

  sops.templates = {
    "lldap/bootstrap/users/authelia.json" = {
      owner = config.users.users.lldap.name;
      group = config.users.users.lldap.group;
      restartUnits = [
        config.systemd.services.lldap.name
      ];

      path = "/var/lib/lldap/bootstrap/users/authelia.json";
      file = pkgs.writers.writeJSON "lldap-user-authelia-template.json" (mkUserFromSops {
        user = "authelia";
        extraArgs = {
          groups = [
            "lldap_admin"
          ];
        };
      });
    };

    "lldap/bootstrap/users/jellyfin.json" = {
      owner = config.users.users.lldap.name;
      group = config.users.users.lldap.group;
      restartUnits = [
        config.systemd.services.lldap.name
      ];

      path = "/var/lib/lldap/bootstrap/users/jellyfin.json";
      file = pkgs.writers.writeJSON "lldap-user-jellyfin-template.json" (mkUserFromSops {
        user = "jellyfin";
        extraArgs = {
          groups = [
            "lldap_strict_readonly"
          ];
        };
      });
    };

    "lldap/bootstrap/users/radicale.json" = {
      owner = config.users.users.lldap.name;
      group = config.users.users.lldap.group;
      restartUnits = [
        config.systemd.services.lldap.name
      ];

      path = "/var/lib/lldap/bootstrap/users/radicale.json";
      file = pkgs.writers.writeJSON "lldap-user-radicale-template.json" (mkUserFromSops {
        user = "radicale";
        extraArgs = {
          groups = [
            "lldap_strict_readonly"
          ];
        };
      });
    };

    "lldap/bootstrap/users/user_1.json" = {
      owner = config.users.users.lldap.name;
      group = config.users.users.lldap.group;
      restartUnits = [
        config.systemd.services.lldap.name
      ];

      path = "/var/lib/lldap/bootstrap/users/user_1.json";
      file = pkgs.writers.writeJSON "lldap-user-1-template.json" (mkUserFromSops {
        user = "user_1";
        extraArgs = {
          groups = [
            autheliaLib.groups.Admins
            autheliaLib.groups.Users
          ];
        };
      });
    };

    "lldap/bootstrap/users/service_jksv.json" = {
      owner = config.users.users.lldap.name;
      group = config.users.users.lldap.group;
      restartUnits = [
        config.systemd.services.lldap.name
      ];

      path = "/var/lib/lldap/bootstrap/users/service_jksv.json";
      file = pkgs.writers.writeJSON "lldap-service-jksv-template.json" (mkUserFromSops {
        user = "service_jksv";
        extraArgs = {
          groups = [
            autheliaLib.groups.Service
          ];
        };
      });
    };

    "lldap/bootstrap/users/service_radicale_holidays.json" = {
      owner = config.users.users.lldap.name;
      group = config.users.users.lldap.group;
      restartUnits = [
        config.systemd.services.lldap.name
      ];

      path = "/var/lib/lldap/bootstrap/users/radicale_holidays.json";
      file = pkgs.writers.writeJSON "lldap-service-radicale-holidays-template.json" (mkUserFromSops {
        user = "service_radicale_holidays";
        extraArgs = {
          groups = [
            autheliaLib.groups.Service
          ];
        };
      });
    };

    "lldap/bootstrap/users/service_calendar_sync.json" = {
      owner = config.users.users.lldap.name;
      group = config.users.users.lldap.group;
      restartUnits = [
        config.systemd.services.lldap.name
      ];

      path = "/var/lib/lldap/bootstrap/users/calendar_sync.json";
      file = pkgs.writers.writeJSON "lldap-service-calendar-sync-template.json" (mkUserFromSops {
        user = "service_calendar_sync";
        extraArgs = {
          groups = [
            autheliaLib.groups.Service
          ];
        };
      });
    };
  };
}
