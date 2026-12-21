{
  config,
  networkingLib,
  systemdLib,
  lib,
  storageLib,
  ...
}:
let
  portsCfg = config.custom.networking.ports.tcp;
in
{
  custom = {
    networking.ports.tcp.zigbee2mqtt = {
      port = 30300;
      openFirewall = false;
    };

    services.caddy.hosts.zigbee2mqtt = {
      upstream = "http://127.0.0.1:${portsCfg.zigbee2mqtt.portStr}";
      auth = {
        policy = "admins";
      };
    };
  };

  systemd.services.zigbee2mqtt = {
    unitConfig = lib.mkMerge [
      (systemdLib.requiresAfter [ config.systemd.services.mosquitto.name ])
      (systemdLib.bindsToAfter [ "dev-ttyZigbee.device" ])
      (systemdLib.writableMountConditions [ storageLib.store ])
    ];

    serviceConfig = {
      LoadCredential = [
        "secrets.yaml:${config.sops.secrets."home-automation/zigbee2mqtt_secrets.yaml".path}"
      ];
      SupplementaryGroups = [
        config.users.groups.zigbee.name
      ];
    };

    environment = {
      ZIGBEE2MQTT_CONFIG_MQTT_USER = "!%d/secrets.yaml mqtt_user";
      ZIGBEE2MQTT_CONFIG_MQTT_PASSWORD = "!%d/secrets.yaml mqtt_password";
      ZIGBEE2MQTT_CONFIG_ADVANCED_NETWORK_KEY = "!%d/secrets.yaml network_key";
    };
  };

  services.zigbee2mqtt = {
    enable = true;
    dataDir = storageLib.storePath "home-automation/zigbee2mqtt";

    settings = {
      homeassistant = {
        enabled = true;
      };

      availability = {
        enabled = true;
      };

      mqtt = {
        base_topic = "zigbee2mqtt";
        server = "mqtt://127.0.0.1:${portsCfg.mosquitto.portStr}";
        keepalive = 60;
        reject_unauthorized = true;
      };

      serial = {
        port = "/dev/ttyZigbee";
        adapter = "zstack";
      };

      frontend = {
        enabled = true;
        host = "127.0.0.1";
        port = portsCfg.zigbee2mqtt.port;
        url = networkingLib.mkLocalUrl "zigbee2mqtt";
      };

      advanced = {
        log_level = "error";
        log_output = [
          "console"
        ];
        channel = 25;
        last_seen = "ISO_8601";
      };
    };
  };
}
