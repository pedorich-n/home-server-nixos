{
  config,
  lib,
  containerLib,
  networkingLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "n8n";
  portsCfg = config.custom.networking.ports.tcp.n8n;

  # The image runs as node (1000:1000). Map that id to the host user, and the
  # gid to `media` for the one mount shared with other services.
  mkMappedVolume =
    gidHost: hostPath: containerPath:
    containerLib.mkIdMappedVolume {
      inherit hostPath containerPath;
      uidMappings = [
        {
          idNamespace = 1000;
          idHost = config.users.users.user.uid;
        }
      ];
      gidMappings = [
        {
          idNamespace = 1000;
          idHost = gidHost;
        }
      ];
    };

  gids = {
    users = config.users.groups.${config.users.users.user.group}.gid;
    media = config.users.groups.media.gid;
  };
in
{
  custom = {
    networking.ports.tcp.n8n = {
      port = 30100;
      openFirewall = false;
    };

    services.caddy.hosts.n8n = {
      upstream = "http://127.0.0.1:${portsCfg.portStr}";
    };
  };

  virtualisation.quadlet.containers.n8n = {
    wantsCaddy = true;
    useGlobalContainers = true;
    storageMounts = [ storageLib.store ];
    usernsAuto.enable = true;

    containerConfig = {
      environments = {
        N8N_DIAGNOSTICS_ENABLED = "false";
        N8N_VERSION_NOTIFICATIONS_ENABLED = "false";

        N8N_HOST = networkingLib.mkLocalDomain "n8n";
        N8N_PROTOCOL = "https";
        N8N_WEBHOOK_URL = networkingLib.mkUrl "n8n";
        N8N_USER_FOLDER = "/home/node";

        N8N_PROXY_HOPS = "1";

        # Yes, they used 3 different separators for multi-value env vars...
        NODES_EXCLUDE = "[]";
        N8N_RESTRICT_FILE_ACCESS_TO = lib.concatStringsSep ";" [
          "/manual-backup"
        ];
        N8N_DISABLED_MODULES = "chat-hub";
        N8N_UNVERIFIED_PACKAGES_ENABLED = "true";

        TZ = config.time.timeZone;
        GENERIC_TIMEZONE = config.time.timeZone;
      };

      volumes = [
        (mkMappedVolume gids.users "${storeRoot}/home" "/home/node")
        (mkMappedVolume gids.media config.custom.manual-backup.root "/manual-backup")
      ];

      publishPorts = [ "127.0.0.1:${portsCfg.portStr}:5678" ];
    };
  };
}
