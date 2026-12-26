{
  autheliaLib,
  config,
  containerLib,
  networkingLib,
  systemdLib,
  lib,
  storageLib,
  ...
}:
let
  inherit (config.virtualisation.quadlet) containers;
  portsCfg = config.custom.networking.ports.tcp;

  storeRoot = storageLib.storePath "immich";
  externalStoreRoot = storageLib.externalDataset "immich-library";

  sharedEnvs = {
    # https://immich.app/docs/install/environment-variables/
    TZ = "${config.time.timeZone}";
    REDIS_HOSTNAME = "immich-valkey";
    DB_HOSTNAME = "immich-postgresql";

  };

  networks = [ "immich-internal.network" ];

  mkMappedVolumeForUserContainerRoot =
    hostPath: containerPath:
    containerLib.mkIdMappedVolume {
      inherit hostPath containerPath;
      uidMappings = [
        {
          idNamespace = 0;
          idHost = config.users.users.user.uid;
        }
      ];

      gidMappings = [
        {
          idNamespace = 0;
          idHost = config.users.groups.${config.users.users.user.group}.gid;
        }
      ];
    };
in
{
  custom.networking.ports.tcp = {
    immich = {
      port = 32100;
      openFirewall = false;
    };
  };

  custom.services.caddy.hosts.immich = {
    upstream = "http://127.0.0.1:${portsCfg.immich.portStr}";
  };

  virtualisation.quadlet = {
    networks = containerLib.mkDefaultNetwork "immich";

    containers = {
      immich-postgresql = {
        usernsAuto.enable = true;
        useGlobalContainers = true;
        storageMounts = [ storageLib.store ];

        containerConfig = {
          environments = sharedEnvs;
          environmentFiles = [ config.sops.secrets."immich/postgresql.env".path ];
          volumes = [
            (containerLib.mkMappedVolumeForUser "${storeRoot}/postgresql" "/var/lib/postgresql/data")
          ];
          shmSize = "128m";
          inherit networks;
          inherit (containerLib.containerIds) user;
        };
      };

      immich-valkey = {
        usernsAuto.enable = true;
        useGlobalContainers = true;
        storageMounts = [ storageLib.store ];

        containerConfig = {
          volumes = [
            (containerLib.mkMappedVolumeForUser "${storeRoot}/redis" "/data")
          ];
          inherit networks;
          inherit (containerLib.containerIds) user;
        };
      };

      immich-machine-learning = {
        useGlobalContainers = true;
        storageMounts = [ storageLib.store ];
        usernsAuto = {
          enable = true;
          size = 65535;
        };

        containerConfig = {
          volumes = [
            # Looks like this container doesn't work properly with both `user` and `userns` set.
            # It spits "permission denied" errors when it tries to write to download ML models.
            # So I'll just leave it running as root inside the container and map volume for root.
            (mkMappedVolumeForUserContainerRoot "${storeRoot}/machine-learning/model-cache" "/cache")
          ];
          inherit networks;
          # inherit (containerLib.containerIds) user;
        };

        unitConfig = systemdLib.requiresAfter [
          containers.immich-valkey.ref
          containers.immich-postgresql.ref
        ];
      };

      immich-server = {
        wantsCaddy = true;
        wantsAuthelia = true;
        useGlobalContainers = true;
        storageMounts = [
          storageLib.store
          (storageLib.externalDataset "immich-library")
        ];
        usernsAuto = {
          enable = true;
          size = 65535;
        };

        containerConfig = {
          environments = sharedEnvs // {
            IMMICH_CONFIG_SERVER_EXTERNAL_DOMAIN = networkingLib.mkLocalUrl "immich";

            IMMICH_CONFIG_MACHINE_LEARNING_CLIP_MODEL_NAME = "ViT-SO400M-16-SigLIP2-384__webli";
            IMMICH_CONFIG_MACHINE_LEARNING_FACIAL_RECOGNITION_MIN_FACES = "5";

            IMMICH_CONFIG_NEW_VERSION_CHECK_ENABLED = "false";
            IMMICH_CONFIG_NIGHTLY_TASKS_START_TIME = "01:00";

            IMMICH_CONFIG_USER_DELETE_DELAY = "30";

            IMMICH_CONFIG_OAUTH_ENABLED = "true";
            IMMICH_CONFIG_OAUTH_ISSUER_URL = autheliaLib.discoveryUrl;
            IMMICH_CONFIG_OAUTH_ROLE_CLAIM = "role";

            IMMICH_HELMET_FILE = "/etc/immich/helmet.json";
            # See https://immich.app/docs/features/monitoring#prometheus
            IMMICH_TELEMETRY_INCLUDE = "all";
          };
          environmentFiles = [ config.sops.secrets."immich/main.env".path ];
          addGroups = [
            (toString config.users.groups.render.gid) # For HW Transcoding
          ];
          devices = [
            "/dev/dri:/dev/dri" # HW Transcoding acceleration. See https://immich.app/docs/features/hardware-transcoding
          ];
          volumes = [
            "/etc/localtime:/etc/localtime:ro"
            "${./helmet.json}:/etc/immich/helmet.json:ro"
            (containerLib.mkMappedVolumeForUser "${storeRoot}/cache/server" "/cache")
            (containerLib.mkMappedVolumeForUser "${storeRoot}/cache/thumbnails" "/data/thumbs")
            (containerLib.mkMappedVolumeForUser "${storeRoot}/cache/profile" "/data/profile")
            (containerLib.mkMappedVolumeForUser externalStoreRoot "/data")
          ];
          publishPorts = [
            "127.0.0.1:${portsCfg.immich.portStr}:2283"
          ];
          inherit networks;
          inherit (containerLib.containerIds) user;
        };

        unitConfig = lib.mkMerge [
          (systemdLib.requiresAfter [
            containers.immich-valkey.ref
            containers.immich-postgresql.ref
          ])
        ];
      };
    };

  };

}
