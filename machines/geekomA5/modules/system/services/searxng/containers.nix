{
  config,
  containerLib,
  networkingLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "searxng";

  portsCfg = config.custom.networking.ports.tcp;

  # SearXNG runs as 977:977 in the container, so we need to map the volume with the correct permissions.
  mkMappedVolumeForCustom =
    hostPath: containerPath:
    containerLib.mkIdMappedVolume {
      inherit hostPath containerPath;
      uidMappings = [
        {
          idNamespace = 0;
          idHost = config.users.users.nobody.uid;
        }
        {
          idNamespace = 977;
          idHost = config.users.users.user.uid;
        }
      ];

      gidMappings = [
        {
          idNamespace = 0;
          idHost = config.users.groups.${config.users.users.nobody.group}.gid;
        }
        {
          idNamespace = 977;
          idHost = config.users.groups.${config.users.users.user.group}.gid;
        }
      ];
    };
in
{
  custom = {
    networking.ports.tcp.searxng = {
      port = 30500;
      openFirewall = false;
    };

    services.caddy.hosts.searxng = {
      upstream = "http://127.0.0.1:${portsCfg.searxng.portStr}";
      routes = [
        {
          path = "/mcp";
          upstream = "http://127.0.0.1:${portsCfg.searxng-mcp.portStr}";
        }
      ];
    };
  };

  virtualisation.quadlet.containers.searxng = {
    useGlobalContainers = true;
    storageMounts = [ storageLib.store ];
    usernsAuto.enable = true;

    containerConfig = {
      environments = {
        SEARXNG_BASE_URL = networkingLib.mkLocalUrl "searxng";
      };
      environmentFiles = [ config.sops.secrets."searxng/main.env".path ];
      publishPorts = [ "127.0.0.1:${portsCfg.searxng.portStr}:8080" ];
      volumes = [
        (mkMappedVolumeForCustom "${storeRoot}/data" "/var/cache/searxng")
        (mkMappedVolumeForCustom "${storeRoot}/config" "/etc/searxng")
      ];
    };
  };

}
