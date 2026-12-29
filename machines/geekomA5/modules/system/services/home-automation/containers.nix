{
  config,
  containerLib,
  systemdLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "home-automation";

  networks = [ "home-automation-internal.network" ];

  portsCfg = config.custom.networking.ports.tcp;
in
{
  custom = {
    networking.ports.tcp.homeassistant = {
      port = 31800;
      openFirewall = false;
    };

    services.caddy.hosts.homeassistant = {
      upstream = "http://127.0.0.1:${portsCfg.homeassistant.portStr}";
    };
  };

  virtualisation.quadlet = {
    networks."home-automation-internal" = {
      networkConfig = {
        name = "home-automation-internal";
        driver = "bridge";
        # Hard-coded because HomeAssistant needs to know the trusted proxies subnet
        subnets = [ "172.32.0.0/24" ];
        gateways = [ "172.32.0.1" ];
      };
    };

    containers = {
      homeassistant = {
        useGlobalContainers = true;
        storageMounts = [ storageLib.store ];
        wantsCaddy = true;
        wantsAuthelia = true;
        usernsAuto = {
          enable = true;
          size = containerLib.containerIds.uid + 500;
        };

        containerConfig = {
          environments = {
            TZ = "${config.time.timeZone}";
          };
          addCapabilities = [ "NET_RAW" ];
          # Home Assistant runs as root in the container, so map container root to the host user.
          volumes = [
            (containerLib.mkUserVolumeWith {
              hostPath = "${storeRoot}/homeassistant";
              containerPath = "/config";
              containerUid = 0;
              containerGid = 0;
            })
            (containerLib.mkUserVolumeWith {
              hostPath = "${storeRoot}/homeassistant/local";
              containerPath = "/.local";
              containerUid = 0;
              containerGid = 0;
            })
            (containerLib.mkUserVolumeWith {
              hostPath = config.sops.secrets."home-automation/homeassistant_secrets.yaml".path;
              containerPath = "/config/secrets.yaml";
              containerUid = 0;
              containerGid = 0;
            })
          ];
          publishPorts = [ "127.0.0.1:${portsCfg.homeassistant.portStr}:8123" ];
          stopTimeout = 90;
          inherit networks;
        };

        serviceConfig = {
          TimeoutStopSec = 120;
        };

        unitConfig = systemdLib.requiresAfter [
          config.systemd.services.mosquitto.name
        ];
      };

    };
  };
}
