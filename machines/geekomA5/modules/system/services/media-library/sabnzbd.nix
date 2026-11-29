{
  config,
  lib,
  pkgs-unstable,
  systemdLib,
  networkingLib,
  ...
}:
let
  portsCfg = config.custom.networking.ports.tcp.sabnzbd;

  usensetRoot = "/mnt/external/data-library/downloads/usenet";
in
{

  custom = {
    networking.ports.tcp.sabnzbd = {
      port = 30900;
      openFirewall = false;
    };

    services.caddy.hosts.sabnzbd = {
      upstream = "http://127.0.0.1:${portsCfg.portStr}";
      auth = "authelia";
      routes = [
        {
          path = "/api*";
          auth = null;
        }
      ];
    };
  };

  systemd.services.sabnzbd = {
    unitConfig = lib.mkMerge [
      (systemdLib.requisiteAfter [
        "zfs.target"
      ])
      (systemdLib.writableMountConditions [
        "/mnt/store"
        "/mnt/external/data-library"
      ])
    ];
  };

  services.sabnzbd = {
    enable = true;
    package = pkgs-unstable.sabnzbd;
    group = "media";

    allowConfigWrite = true;
    secretFiles = [
      config.sops.templates."media-library/sabnzbd/secrets.ini".path
    ];
    settings = {
      misc = {
        host = "127.0.0.1";
        port = portsCfg.port;
        inet_exposure = "none";
        host_whitelist = networkingLib.mkLocalDomain "sabnzbd";
        direct_unpack = true;
        enable_all_par = true; # Download all par2 files

        download_dir = "${usensetRoot}/incomplete";
        complete_dir = "${usensetRoot}/complete";
        permissions = "775";

        helpful_warnings = false;
      };
      categories = {
        "*" = {
          name = "*";
          priority = 0;
          order = 0;
          pp = 3; # PostProcessing: Download + Repair + Unpack + Delete
          dir = "";
        };
        movies = {
          name = "movies";
          priority = -100;
          order = 1;
          dir = "movies";
        };
        tv = {
          name = "tv";
          priority = -100;
          order = 2;
          dir = "tv";
        };
        audiobooks = {
          name = "audiobooks";
          priority = -100;
          order = 3;
          dir = "audiobooks";
        };
        prowlarr = {
          name = "prowlarr";
          priority = -100;
          order = 4;
          dir = "prowlarr";
        };
        music = {
          name = "music";
          priority = -100;
          order = 5;
          dir = "music";
        };
      };

      servers = {
        blocknews = {
          enable = true;
          name = "blocknews";
          displayname = "Blocknews";
          host = "asnews.blocknews.net";
          port = 563;
          ssl = true;
          connections = 65;
          quota = "2500G";
          priority = 10;
        };

        thundernews = {
          enable = true;
          name = "thundernews";
          displayname = "Thundernews";
          host = "secure.us.thundernews.com";
          port = 563;
          ssl = true;
          connections = 50;
          quota = "470G";
          priority = 50;
        };
      };
    };
  };
}
