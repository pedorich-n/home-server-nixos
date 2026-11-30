{
  config,
  lib,
  networkingLib,
  pkgs,
  systemdLib,
  storageLib,
  ...
}:
let
  socketPath = "/run/forgejo/forgejo.sock";
in
{
  custom = {
    services.caddy.hosts.forgejo = {
      domain = networkingLib.mkLocalDomain "git";
      upstream = "unix/${socketPath}";
    };
  };

  # Needed to access the socket file
  systemd.services.caddy.serviceConfig.SupplementaryGroups = [
    config.services.forgejo.group
  ];

  systemd.services.forgejo.unitConfig = systemdLib.writableMountConditions [ storageLib.store ];

  services = {
    forgejo = {
      enable = true;
      package = pkgs.forgejo-lts;

      useWizard = false;

      repositoryRoot = storageLib.storePath "forgejo/repositories";

      database = {
        type = "sqlite3";
      };

      secrets = {
        security = {
          SECRET_KEY = lib.mkForce config.sops.secrets."forgejo/secrets/secret_key".path;
          INTERNAL_TOKEN = lib.mkForce config.sops.secrets."forgejo/secrets/internal_token".path;
        };
      };

      settings = {
        log = {
          LEVEL = "Info";
          LOGGER_ROUTER_MODE = ""; # Disable
          LOGGER_ACCESS_MODE = ""; # Disable
          LOGGER_XORM_MODE = ""; # Disable
        };
        server = {
          ROOT_URL = networkingLib.mkLocalUrl "git";
          DOMAIN = networkingLib.mkLocalDomain "git";
          PROTOCOL = "http+unix";
          HTTP_ADDR = socketPath;
          UNIX_SOCKET_PERMISSION = "660";
          SSH_PORT = lib.head config.services.openssh.ports;
        };
        service = {
          DISABLE_REGISTRATION = true;
        };
        session = {
          COOKIE_SECURE = true;
        };
        oauth2 = {
          ENABLED = false;
        };
        oauth2_client = {
          ENABLE_OPENID_SIGNIN = true;
          ENABLE_AUTO_REGISTRATION = true;
          # Can be set to one of "nickname", "email" or "userid".
          USERNAME = "nickname";
        };
        # Those have to be declared using string keys, because the INI converter doesn't support such level of nested attributes.
        "cron.update_checker".ENABLED = false;
        "cron.git_gc_repositories".ENABLED = true;
        "cron.delete_old_system_notices".ENABLED = true;
      };
    };

  };
}
