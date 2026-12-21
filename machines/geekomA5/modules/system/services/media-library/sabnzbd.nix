{
  config,
  pkgs-unstable,
  systemdLib,
  networkingLib,
  storageLib,
  ...
}:
let
  portsCfg = config.custom.networking.ports.tcp.sabnzbd;

  usenetRoot = "/mnt/external/data-library/downloads/usenet";
in
{

  custom = {
    networking.ports.tcp.sabnzbd = {
      port = 30900;
      openFirewall = false;
    };

    services.caddy.hosts.sabnzbd = {
      upstream = "http://127.0.0.1:${portsCfg.portStr}";
      auth = {
        policy = "admins";
      };
      routes = [
        {
          path = "/api*";
          auth = null;
        }
      ];
    };
  };

  systemd.services.sabnzbd = {
    hardening.enable = true;

    unitConfig = systemdLib.writableMountConditions [
      storageLib.store
      (storageLib.externalDataset "data-library")
    ];

    serviceConfig = {
      ReadWritePaths = [ (storageLib.externalDataset "data-library") ];

      # Pre-start script needs chown for generating the config file
      SystemCallFilter = [
        "@system-service"
        "~@privileged"
        "@chown"
      ];
    };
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

        download_dir = "${usenetRoot}/incomplete";
        complete_dir = "${usenetRoot}/complete";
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
        books = {
          name = "books";
          priority = -100;
          order = 6;
          dir = "books";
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
