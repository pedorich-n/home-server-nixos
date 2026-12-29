{
  config,
  pkgs,
  containerLib,
  systemdLib,
  networkingLib,
  autheliaLib,
  lib,
  storageLib,
  ...
}:
let
  inherit (config.virtualisation.quadlet) containers;

  storeRoot = storageLib.storePath "librechat";

  networks = [ "librechat-internal.network" ];

  portsCfg = config.custom.networking.ports.tcp.librechat;

  settings = pkgs.callPackage ./_config.nix {
    inherit networkingLib;
    mcpServersCfg = config.custom.managed-files.mcp-servers;
  };
in
{
  custom = {
    networking.ports.tcp.librechat = {
      port = 31600;
      openFirewall = false;
    };

    services.caddy.hosts.chat = {
      upstream = "http://127.0.0.1:${portsCfg.portStr}";
    };
  };

  virtualisation.quadlet = {
    networks = containerLib.mkDefaultNetwork "librechat";

    containers = {
      librechat-mongodb = {
        usernsAuto.enable = true;
        useGlobalContainers = true;
        storageMounts = [ storageLib.store ];

        containerConfig = {
          stopTimeout = 60;

          volumes = [
            (containerLib.mkUserVolume "${storeRoot}/mongodb" "/data/db")
          ];
          inherit networks;
          inherit (containerLib.containerIds) user;
        };

        serviceConfig = {
          TimeoutStopSec = 90;
        };
      };

      librechat-postgresql = {
        usernsAuto.enable = true;
        useGlobalContainers = true;
        storageMounts = [ storageLib.store ];

        containerConfig = {
          environmentFiles = [ config.sops.secrets."librechat/postgresql.env".path ];
          volumes = [
            (containerLib.mkUserVolume "${storeRoot}/postgresql" "/var/lib/postgresql/data")
          ];
          inherit networks;
          inherit (containerLib.containerIds) user;
        };
      };

      librechat-rag = {
        usernsAuto.enable = true;
        useGlobalContainers = true;
        useDigest = true;

        containerConfig = {
          environments = {
            DB_HOST = "librechat-postgresql";
            RAG_PORT = "8000";
          };
          environmentFiles = [
            config.sops.secrets."librechat/rag.env".path
            config.sops.secrets."librechat/apis.env".path
          ];
          inherit networks;
        };

        unitConfig = lib.mkMerge [
          (systemdLib.requiresAfter [
            containers.librechat-postgresql.ref
          ])
        ];
      };

      librechat-server = {
        # The container runs as 1000:1000 (node:node) and there is no way to change it, basically.
        # Setting `user` or `UID/GID` doesnt work. There are multiple issues raised in the repo about this:
        # - https://github.com/danny-avila/LibreChat/discussions/2939
        # - https://github.com/danny-avila/LibreChat/discussions/6846
        # - https://github.com/danny-avila/LibreChat/discussions/4735
        usernsAuto.enable = true;
        useGlobalContainers = true;
        storageMounts = [ storageLib.store ];
        wantsCaddy = true;
        wantsAuthelia = true;

        containerConfig = {
          environments = {
            MONGO_URI = "mongodb://librechat-mongodb:27017/LibreChat";
            RAG_API_URL = "http://librechat-rag:8000";

            TRUST_PROXY = "1";
            DOMAIN_CLIENT = networkingLib.mkLocalUrl "chat";
            DOMAIN_SERVER = networkingLib.mkLocalUrl "chat";

            SEARCH = "false";

            ALLOW_REGISTRATION = "false";
            ALLOW_SOCIAL_LOGIN = "true";
            ALLOW_SOCIAL_REGISTRATION = "true";
            OPENID_BUTTON_LABEL = "Log in with Authelia";
            OPENID_ISSUER = autheliaLib.issuerUrl;
            OPENID_CALLBACK_URL = "/oauth/openid/callback";
            OPENID_SCOPE = "openid profile email roles";
            OPENID_ADMIN_ROLE = "admin";
            OPENID_ADMIN_ROLE_TOKEN_KIND = "userinfo";
            OPENID_ADMIN_ROLE_PARAMETER_PATH = "roles";
            OPENID_USERNAME_CLAIM = "preferred_username";
            OPENID_NAME_CLAIM = "name";
            OPENID_USE_END_SESSION_ENDPOINT = "false";
          };
          environmentFiles = [
            config.sops.secrets."librechat/server.env".path
            config.sops.secrets."librechat/apis.env".path
            config.sops.secrets."librechat/mcps.env".path
          ];
          # LibreChat runs as 1000:1000 in the container, with no real way to remap it,
          # so we need to map the volumes with the correct permissions.
          volumes = [
            (containerLib.mkUserVolumeWith {
              hostPath = "${storeRoot}/server/images";
              containerPath = "/app/client/public/images";
              containerUid = 1000;
              containerGid = 1000;
            })
            (containerLib.mkUserVolumeWith {
              hostPath = "${storeRoot}/server/uploads";
              containerPath = "/app/uploads";
              containerUid = 1000;
              containerGid = 1000;
            })
            (containerLib.mkUserVolumeWith {
              hostPath = "${storeRoot}/server/logs";
              containerPath = "/app/logs";
              containerUid = 1000;
              containerGid = 1000;
            })
            "${settings}:/app/librechat.yaml:ro"
            "/run/user/${toString config.users.users.podman-runner.uid}/podman/podman.sock:/run/podman.sock"
          ];

          publishPorts = [ "127.0.0.1:${portsCfg.portStr}:3080" ];
          inherit networks;
        };

        unitConfig = lib.mkMerge [
          (systemdLib.requiresAfter [
            containers.librechat-rag.ref
            containers.librechat-mongodb.ref
          ])
        ];
      };

    };
  };

}
