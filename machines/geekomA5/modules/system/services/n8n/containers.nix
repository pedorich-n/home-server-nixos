{
  config,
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
        N8N_PORT = "5678";
        N8N_PROTOCOL = "https";
        N8N_WEBHOOK_URL = networkingLib.mkUrl "n8n";
        N8N_USER_FOLDER = "/home/node";

        N8N_PROXY_HOPS = "1";

        N8N_SKIP_AUTH_ON_OAUTH_CALLBACK = "true";
        # Yes, they used 3 different separators for multi-value env vars...
        NODES_EXCLUDE = "[]";
        N8N_RESTRICT_FILE_ACCESS_TO = config.custom.manual-backup.root;
        N8N_DISABLED_MODULES = "chat-hub";

        NODE_ENV = "production";
        TZ = config.time.timeZone;
        GENERIC_TIMEZONE = config.time.timeZone;
      };

      volumes = [
        (mkMappedVolume config.users.groups.${config.users.users.user.group}.gid "${storeRoot}/home" "/home/node")
        (mkMappedVolume config.users.groups.media.gid config.custom.manual-backup.root config.custom.manual-backup.root)
      ];

      publishPorts = [ "127.0.0.1:${portsCfg.portStr}:5678" ];
    };
  };
}
