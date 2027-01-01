{
  autheliaLib,
  config,
  containerLib,
  networkingLib,
  storageLib,
  ...
}:
let
  portsCfg = config.custom.networking.ports.tcp;

  networks = [ "immich-memories-internal.network" ];

  storeRoot = storageLib.storePath "immich-memories";
  gpuBox = "192.168.10.11:8092";
  gateway = "172.33.0.1";
in
{
  custom = {
    networking.ports.tcp.immich-memories = {
      port = 33400;
      openFirewall = false;
    };

    services.caddy.hosts.immich-memories = {
      upstream = portsCfg.immich-memories.loopbackUrl;
    };
  };

  virtualisation.quadlet = {
    networks.immich-memories-internal = {
      networkConfig = {
        name = "immich-memories-internal";
        driver = "bridge";
        # Fixed subnet for predictable container addressing and trusted_proxies.
        subnets = [ "172.33.0.0/24" ];
        gateways = [ gateway ];
      };
    };

    containers.immich-memories = {
      wantsCaddy = true;
      wantsAuthelia = true;
      useGlobalContainers = true;
      storageMounts = [ storageLib.store ];
      usernsAuto = {
        enable = true;
        size = 65535;
      };

      containerConfig = {
        environments = {
          TZ = config.time.timeZone;
          IMMICH_URL = networkingLib.mkLocalUrl "immich";

          IMMICH_MEMORIES_DEPLOYMENT_TIER = "gpu";
          IMMICH_MEMORIES_INFERENCE__FACTS_BASE_URL = "http://${gpuBox}";
          IMMICH_MEMORIES_EDITORIAL__PREPARATION__CAPTION_BASE_URL = "http://${gpuBox}/v1";
          IMMICH_MEMORIES_RENDER__WORKER_BASE_URL = "http://${gpuBox}/render";
          IMMICH_MEMORIES_RENDER__ALLOW_INSECURE_HTTP = "true";
          IMMICH_MEMORIES_RENDER__FALLBACK_TO_LOCAL = "true";
          IMMICH_MEMORIES_INFERENCE__FALLBACK_TO_LOCAL = "true";

          IMMICH_MEMORIES_AUTH__ENABLED = "true";
          IMMICH_MEMORIES_AUTH__PROVIDER = "oidc";
          IMMICH_MEMORIES_AUTH__ISSUER_URL = autheliaLib.issuerUrl;
          IMMICH_MEMORIES_AUTH__PUBLIC_URL = networkingLib.mkLocalUrl "immich-memories";
          IMMICH_MEMORIES_AUTH__TRUSTED_PROXIES = builtins.toJSON [ gateway ];
          IMMICH_MEMORIES_SERVER__SECURE_COOKIES = "true";

          IMMICH_MEMORIES_UPLOAD__ALBUM_NAME = "Memories";
          IMMICH_MEMORIES_UPLOAD__FILM_TAGS = "true";

          IMMICH_MEMORIES_NO_SURVEY = "1";
        };
        environmentFiles = [ config.sops.secrets."immich-memories/main.env".path ];
        volumes = [
          (containerLib.mkUserVolumeWith {
            hostPath = "${storeRoot}/config";
            containerPath = "/home/immich/.immich-memories";
            containerUid = 1000;
            containerGid = 1000;
          })
          (containerLib.mkUserVolumeWith {
            hostPath = "${storeRoot}/output";
            containerPath = "/app/output";
            containerUid = 1000;
            containerGid = 1000;
          })
        ];
        publishPorts = [ "${portsCfg.immich-memories.loopbackAddr}:8080" ];
        inherit networks;
      };

      serviceConfig = {
        MemoryHigh = "7G";
        MemoryMax = "8G";
      };
    };
  };
}
