{
  config,
  pkgs,
  containerLib,
  autheliaLib,
  networkingLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "media-library/recyclarr";

  portsCfg = config.custom.networking.ports.tcp;

  recyclarrConfig = pkgs.callPackage ./recyclarr/_config.nix { };
in
{
  custom = {
    networking.ports.tcp.recyclarr = {
      port = 32600;
      openFirewall = false;
    };

    networking.ports.tcp.recyclarr-management = {
      port = 32601;
      openFirewall = false;
    };

    services.caddy.hosts.recyclarr = {
      upstream = "http://127.0.0.1:${portsCfg.recyclarr.portStr}";
      auth = "authelia";
    };
  };

  networking.firewall.interfaces."podman+" = {
    # Recyclarr reaches Radarr and Sonarr through host.containers.internal.
    allowedTCPPorts = [
      portsCfg.radarr.port
      portsCfg.sonarr.port
    ];
  };

  virtualisation.quadlet.containers.recyclarr = {
    wantsCaddy = true;
    wantsAuthelia = true;
    useGlobalContainers = true;
    storageMounts = [ storageLib.store ];
    usernsAuto.enable = true;

    containerConfig = {
      environments = {
        TZ = config.time.timeZone;

        RECYCLARR_CONFIG_DIR = "/config";
        RECYCLARR_STATE_DIR = "/state";
        RECYCLARR_DATA_DIR = "/data";

        RADARR_URL = "http://host.containers.internal:${portsCfg.radarr.portStr}";
        SONARR_URL = "http://host.containers.internal:${portsCfg.sonarr.portStr}";

        RECYCLARR_AUTH_OIDC_ISSUER = autheliaLib.issuerUrl;
        RECYCLARR_AUTH_OIDC_REDIRECT_URL = "${networkingLib.mkLocalUrl "recyclarr"}/api/v1/auth/oidc/callback";
        RECYCLARR_AUTH_OIDC_AUTO_REDIRECT = "true";
      };
      environmentFiles = [ config.sops.secrets."media-library/recyclarr.env".path ];
      volumes = [
        "${recyclarrConfig}:/config:ro"
        (containerLib.mkMappedVolumeForUser "${storeRoot}/state" "/state")
        (containerLib.mkMappedVolumeForUser "${storeRoot}/data" "/data")
      ];
      publishPorts = [
        "127.0.0.1:${portsCfg.recyclarr.portStr}:7982"
        "127.0.0.1:${portsCfg.recyclarr-management.portStr}:7983"
      ];
      inherit (containerLib.containerIds) user;
    };
  };
}
