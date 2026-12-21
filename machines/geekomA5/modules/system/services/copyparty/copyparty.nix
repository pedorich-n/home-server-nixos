{
  config,
  pkgs,
  systemdLib,
  lib,
  storageLib,
  ...
}:
let
  root = storageLib.externalDataset "data-library";

  socketPath = "/run/copyparty/copyparty.sock";
in
{
  custom.services.caddy.hosts.copyparty = {
    upstream = "unix/${socketPath}";
    auth = {
      mode = "authelia-basic";
      policy = "service";
    };
  };

  systemd.services.caddy.serviceConfig.SupplementaryGroups = [
    config.services.copyparty.group
  ];

  systemd.services.copyparty = {
    hardening.enable = true;

    unitConfig = systemdLib.writableMountConditions [ (storageLib.externalDataset "data-library") ];

    serviceConfig = {
      SupplementaryGroups = [
        config.users.groups.media.gid
        config.services.caddy.group
      ];
      UMask = lib.mkForce "002"; # rwx rwx r-x
      RuntimeDirectoryMode = lib.mkForce "0750"; # Default is 0700, but we need caddy to access the socket.

      # copyparty chowns the unix socket to the caddy group at startup and applies the `media` gid to uploads
      SystemCallFilter = [
        "@system-service"
        "~@privileged"
        "@chown"
      ];
    };
  };

  services = {
    copyparty = {
      enable = true;
      package = pkgs.copyparty.override {
        withZeroMQ = false;
        withFTP = false;
      };

      settings = {
        i = "unix:660:caddy:${socketPath}"; # Unix socket for Caddy
        http-only = true; # Disable TLS, use HTTP only since we are behind a reverse proxy
        no-crt = true; # Disable certificate generation

        rproxy = "1"; # Enable reverse proxy mode
        idp-h-usr = "Remote-User"; # Reverse proxy header for username
        idp-h-grp = "Remote-Groups"; # Reverse proxy header for groups
        idp-store = "0"; # Do not store users/groups from IdP in the DB

        hist = "/var/lib/copyparty/history"; # Cache location

        gid = config.users.groups.media.gid; # GID for upload/create/mkdir operations
        chmod-d = "775"; # Permissions for created directories
        chmod-f = "664"; # Permissions for created files
      };

      volumes = {
        "/" = {
          path = root;
          access = {
            # Read: all users in the Users group
            "r" = "@Users";
            # Read, Write, Move, Delete, Admin: only users in the Admins group
            "A" = "@Admins";
          };
        };

        "/share" = {
          path = "${root}/share";
          access = {
            # Read, Write, Move, Delete: all users in the Users group
            "rwmd" = "@Users";
            # Admin: only users in the Admins group
            "a" = "@Admins";
          };
        };

        "/switch-saves" = {
          path = storageLib.storePath "manual-backup/switch/saves/jksv";
          access = {
            # Read: all logged in users can read
            "r" = "@acct";
            # Write, Move, Delete: only users in the Admins, Service groups
            "wmd" = [
              "@Admins"
              "@Service"
            ];
            # Admin: only users in the Admins group
            "a" = "@Admins";
          };
        };

        "/tomb" = {
          path = "/mnt/tomb";
          access = {
            # Read, Write, Move, Delete, Admin: only users in the Admins group
            "A" = "@Admins";
          };
        };
      };
    };
  };
}
