{
  config,
  systemdLib,
  lib,
  pkgs-unstable,
  storageLib,
  ...
}:
let
  portsCfg = config.custom.networking.ports.tcp.radarr;
in
{
  custom = {
    networking.ports.tcp.radarr = {
      port = 31200;
      openFirewall = false;
    };

    services.caddy.hosts.radarr = {
      upstream = "http://127.0.0.1:${portsCfg.portStr}";
      auth = {
        policy = "admins";
      };
      routes = [
        {
          path = "/api*";
          auth = null;
        }
        {
          path = "/ping";
          auth = null;
        }
      ];
    };
  };

  systemd.services.radarr = {
    unitConfig = lib.mkMerge [
      (systemdLib.wantsAfter [
        "qbittorrent.service"
        config.systemd.services.sabnzbd.name
      ])
      (systemdLib.writableMountConditions [
        storageLib.store
        (storageLib.externalDataset "data-library")
      ])
    ];

    serviceConfig = {
      UMask = lib.mkForce "002"; # 664 for files, 775 for dirs
    };
  };

  services.radarr = {
    enable = true;
    package = pkgs-unstable.radarr;
    group = "media";
    dataDir = storageLib.storePath "media-library/radarr";

    environmentFiles = [
      config.sops.secrets."media-library/radarr.env".path
    ];

    settings = {
      app = {
        instanceName = "Radarr";
        launchBrowser = false;
      };
      auth = {
        method = "External";
        required = "Enabled";
      };
      log = {
        level = "Info";
      };
      server = {
        bindAddress = "0.0.0.0";
        port = portsCfg.port;
        enableSsl = false;
      };
    };
  };
}
