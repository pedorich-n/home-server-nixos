{
  config,
  systemdLib,
  lib,
  pkgs-unstable,
  storageLib,
  ...
}:
let
  portsCfg = config.custom.networking.ports.tcp.sonarr;
in
{
  custom = {
    networking.ports.tcp.sonarr = {
      port = 31100;
      openFirewall = false;
    };

    services.caddy.hosts.sonarr = {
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

  systemd.services.sonarr = {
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

  services.sonarr = {
    enable = true;
    package = pkgs-unstable.sonarr;
    group = "media";
    dataDir = storageLib.storePath "media-library/sonarr";

    environmentFiles = [
      config.sops.secrets."media-library/sonarr.env".path
    ];

    settings = {
      app = {
        instanceName = "Sonarr";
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
