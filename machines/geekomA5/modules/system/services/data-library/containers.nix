{
  config,
  lib,
  pkgs,
  containerLib,
  systemdLib,
  networkingLib,
  storageLib,
  ...
}:
let
  inherit (config.virtualisation.quadlet) containers;

  networks = [ "data-library-internal.network" ];

  defaultEnvs = {
    TZ = "${config.time.timeZone}";
  };

  storeRoot = storageLib.storePath "data-library";
  externalStoreRoot = storageLib.externalDataset "data-library";

  afterDownloaders = systemdLib.wantsAfter [
    containers.qbittorrent.ref
    containers.gluetun.ref
    config.systemd.services.sabnzbd.name
  ];

  portsCfg = config.custom.networking.ports.tcp;

  # CWA's s6 init runs as root, chowns its volumes, and then drops permissions to PUID/GUID.
  # So we need to idmap volumes for both users
  mkMappedVolumeForCwa =
    {
      hostPath,
      containerPath,
      hostGroup,
    }:
    containerLib.mkIdMappedVolume {
      inherit hostPath containerPath;

      uidMappings = [
        {
          idNamespace = 0;
          idHost = config.users.users.nobody.uid;
        }
        {
          idNamespace = containerLib.containerIds.uid;
          idHost = config.users.users.user.uid;
        }
      ];

      gidMappings = [
        {
          idNamespace = 0;
          idHost = config.users.groups.${config.users.users.nobody.group}.gid;
        }
        {
          idNamespace = containerLib.containerIds.gid;
          idHost = hostGroup;
        }
      ];
    };

  # Set in AirVPN client area settings
  vpnForwardedPort = 48445;
in
{
  custom = {
    networking.ports.tcp = {
      gluetun-health = {
        port = 30700;
        openFirewall = false;
      };
      gluetun-control = {
        port = 30701;
        openFirewall = false;
      };
      qbittorrent = {
        port = 30800;
        openFirewall = false;
      };
      shelfmark = {
        port = 31400;
        openFirewall = false;
      };
      audiobookshelf = {
        port = 31900;
        openFirewall = false;
      };
      mousehole = {
        port = 31300;
        openFirewall = false;
      };
      cwa = {
        port = 31700;
        openFirewall = false;
      };
    };

    services.caddy.hosts = {
      qbittorrent = {
        upstream = "http://127.0.0.1:${portsCfg.qbittorrent.portStr}";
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
      shelfmark = {
        upstream = "http://127.0.0.1:${portsCfg.shelfmark.portStr}";
      };
      audiobookshelf = {
        upstream = "http://127.0.0.1:${portsCfg.audiobookshelf.portStr}";
      };
      mousehole = {
        upstream = "http://127.0.0.1:${portsCfg.mousehole.portStr}";
        auth = {
          policy = "admins";
        };
        routes = [
          {
            path = "/health";
            auth = null;
          }
        ];
      };
      cwa = rec {
        upstream = "http://127.0.0.1:${portsCfg.cwa.portStr}";
        extraConfig = ''
          # CWA trusts Remote-User once reverse-proxy auth is on, so a client must never set it
          request_header -Remote-User
          request_header -Remote-Groups
          request_header -Remote-Email
          request_header -Remote-Name

          @proxyAuthPaths path /opds* /kosync/users/* /kosync/syncs/*
          handle @proxyAuthPaths {
            import forward-auth-authelia-basic
            # OPDS only falls back to the proxy header when no Authorization header is present
            request_header -Authorization
            reverse_proxy ${upstream}
          }
        '';
      };
    };

    # CWA's OPDS/KoSync paths use forward-auth directly in extraConfig rather than a Caddy host auth block.
    services.authelia.extraRules = [
      {
        domain = config.custom.services.caddy.hosts.cwa.domain;
        policy = "users";
      }
    ];
  };

  systemd = {
    services = {
      gluetun-port-watchdog = {
        description = "Watch the VPN forwarded port and recover gluetun when it stops working";
        wants = [ "network-online.target" ];
        after = [ "network-online.target" ];
        onFailure = [ "gluetun-recover.service" ];
        environment = {
          VPN_FORWARDED_PORT = toString vpnForwardedPort;
          GLUETUN_HEALTH_PORT = portsCfg.gluetun-health.portStr;
          GLUETUN_CONTROL_PORT = portsCfg.gluetun-control.portStr;
        };
        serviceConfig = {
          Type = "oneshot";
          ExecStart = lib.getExe pkgs.gluetun-port-watchdog;
          StateDirectory = "gluetun-port-watchdog";
          TimeoutStartSec = 120;
          UMask = "0077";
        };

        hardening = {
          enable = true;
          dynamicUser = true;
        };
      };

      gluetun-recover = {
        description = "Restart gluetun after the forwarded-port watchdog requests recovery";
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${lib.getExe' config.systemd.package "systemctl"} restart gluetun.service";
          TimeoutStartSec = 960;

          ProtectSystem = "full";
          RemoveIPC = true;
          RestrictAddressFamilies = [ "AF_UNIX" ];
          UMask = "0077";
        };

        hardening = {
          enable = true;
        };
      };
    };

    timers.gluetun-port-watchdog = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "5min";
        OnUnitInactiveSec = "5min";
        AccuracySec = "30s";
      };
    };
  };

  virtualisation.quadlet = {
    networks = containerLib.mkDefaultNetwork "data-library";

    containers = {
      gluetun = {
        wantsCaddy = true;
        useGlobalContainers = true;

        containerConfig = {
          addCapabilities = [
            "NET_ADMIN"
            "NET_RAW"
          ];
          devices = [ "/dev/net/tun:/dev/net/tun" ];
          environments = {
            BLOCK_MALICIOUS = "off";

            VPN_TYPE = "wireguard";
            SERVER_COUNTRIES = "Japan";
            VPN_SERVICE_PROVIDER = "airvpn";
            FIREWALL_VPN_INPUT_PORTS = toString vpnForwardedPort;

            HTTP_CONTROL_SERVER_LOG = "off";
            HEALTH_SERVER_ADDRESS = "0.0.0.0:9999";
          };
          environmentFiles = [ config.sops.secrets."data-library/gluetun.env".path ];
          # https://github.com/qdm12/gluetun/blob/ddd9f4d0210c35d062896ffa2c7dc6e585deddfb/Dockerfile#L226
          healthCmd = "/gluetun-entrypoint healthcheck";
          healthStartPeriod = "15s";
          healthTimeout = "5s";
          healthInterval = "30s";
          healthRetries = 5;
          notify = "healthy";
          volumes = [
            "${./gluetun/config.toml}:/gluetun/auth/config.toml"
          ];
          publishPorts = [
            "127.0.0.1:${portsCfg.qbittorrent.portStr}:8080" # Qbittorrent Web UI
            "127.0.0.1:${portsCfg.mousehole.portStr}:5010" # Mousehole Web UI
            "127.0.0.1:${portsCfg.gluetun-health.portStr}:9999" # Gluetun health-check endpoint
            "127.0.0.1:${portsCfg.gluetun-control.portStr}:8000" # Gluetun control API
          ];
          inherit networks;
        };
      };

      qbittorrent = {
        useGlobalContainers = true;
        storageMounts = [
          storageLib.store
          (storageLib.externalDataset "data-library")
        ];
        usernsAuto = {
          enable = true;
          size = containerLib.containerIds.uid + 500;
        };

        containerConfig = {
          environments = defaultEnvs // {
            inherit (containerLib.containerIds) PUID PGID;
            UMASK = "002"; # 664 for files, 775 for dirs
          };
          volumes = [
            (containerLib.mkMappedVolumeForUser "${storeRoot}/qbittorrent/config" "/config")
            (containerLib.mkMappedVolumeForUserMedia "${externalStoreRoot}/downloads/torrent" "/data/downloads/torrent")
            "${./qbittorrent/auto_unrar.sh}:/opt/scripts/auto_unrar.sh"
          ];
          networks = [ containers.gluetun.ref ];
        };

        unitConfig = lib.mkMerge [
          {
            Wants = [
              containers.gluetun.ref
            ];
          }
          (systemdLib.bindsToAfter [
            containers.gluetun.ref
          ])
        ];

        serviceConfig = {
          RestartSec = 5;
        };
      };

      mousehole = {
        wantsCaddy = true;
        useGlobalContainers = true;
        storageMounts = [ storageLib.store ];
        usernsAuto.enable = true;
        wantsAuthelia = true;

        containerConfig = {
          environments = defaultEnvs // {
            MOUSEHOLE_ALLOWED_ORIGINS = networkingLib.mkLocalUrl "mousehole";
            MOUSEHOLE_ALLOWED_HOSTS = networkingLib.mkLocalDomain "mousehole";
            MOUSEHOLE_INSECURE_ALLOW_NO_AUTH = "true"; # Use Authelia for authentication
            MOUSEHOLE_HTTPS_ONLY_COOKIES = "true";
          };
          volumes = [
            (containerLib.mkMappedVolumeForUser "${storeRoot}/mousehole" "/var/lib/mousehole")
          ];
          networks = [ containers.gluetun.ref ];
          inherit (containerLib.containerIds) user;
        };

        unitConfig = lib.mkMerge [
          {
            PartOf = [
              containers.gluetun.ref
            ];
          }
          (systemdLib.bindsToAfter [
            containers.gluetun.ref
          ])
        ];

        serviceConfig = {
          RestartSec = 5;
        };
      };

      audiobookshelf = {
        wantsCaddy = true;
        useGlobalContainers = true;
        storageMounts = [
          storageLib.store
          (storageLib.externalDataset "data-library")
        ];
        usernsAuto.enable = true;
        wantsAuthelia = true;

        containerConfig = {
          environments = defaultEnvs // {
            PORT = "8080";
          };
          volumes = [
            (containerLib.mkMappedVolumeForUser "${storeRoot}/audiobookshelf/config" "/config")
            (containerLib.mkMappedVolumeForUser "${storeRoot}/audiobookshelf/metadata" "/metadata")
            (containerLib.mkMappedVolumeForUserMedia "${externalStoreRoot}/media/audiobooks" "/audiobooks")
            (containerLib.mkMappedVolumeForUserMedia "${externalStoreRoot}/media/podcasts" "/podcasts")
          ];
          publishPorts = [ "127.0.0.1:${portsCfg.audiobookshelf.portStr}:8080" ];
          inherit networks;
          inherit (containerLib.containerIds) user;
        };
      };

      shelfmark = {
        wantsCaddy = true;
        useGlobalContainers = true;
        storageMounts = [
          storageLib.store
          (storageLib.externalDataset "data-library")
        ];
        wantsAuthelia = true;
        usernsAuto = {
          enable = true;
          size = 65535;
        };

        containerConfig = {
          environments = defaultEnvs // {
            inherit (containerLib.containerIds) PUID PGID;
            UMASK = "002"; # 664 for files, 775 for dirs

            HIDE_LOCAL_AUTH = "true";
            SESSION_COOKIE_SECURE = "true";

            # Sometimes it takes too long to go trough all permutations of
            # book, author, series names in different languages that search request times out.
            # So it's better to set it dynamically from the UI
            # BOOK_LANGUAGE = "en,ru,uk";
            SEARCH_MODE = "universal";
            DEFAULT_RELEASE_SOURCE = "prowlarr";

            INGEST_DIR = "/data/ingest/books";
            CALIBRE_WEB_URL = networkingLib.mkLocalUrl "cwa";
            FILE_ORGANIZATION = "rename";
            TEMPLATE_RENAME = "{Author} - {Title} ({Year})";

            AUDIOBOOK_LIBRARY_URL = networkingLib.mkLocalUrl "audiobookshelf";
            DESTINATION_AUDIOBOOK = "/data/media/audiobooks";
            HARDLINK_TORRENTS_AUDIOBOOK = "true";
            FILE_ORGANIZATION_AUDIOBOOK = "organize";
            TEMPLATE_AUDIOBOOK_ORGANIZE = "{Author}/{Series/}{SeriesPosition - }{Title}/{PartNumber - }{Title}";

            HARDCOVER_ENABLED = "true";
            OPENLIBRARY_ENABLED = "true";

            PROWLARR_ENABLED = "true";
            PROWLARR_URL = networkingLib.mkLocalUrl "prowlarr";

            PROWLARR_TORRENT_CLIENT = "qbittorrent";
            QBITTORRENT_URL = networkingLib.mkLocalUrl "qbittorrent";
            QBITTORRENT_CATEGORY = "books";
            QBITTORRENT_CATEGORY_AUDIOBOOK = "audiobooks";

            PROWLARR_USENET_CLIENT = "sabnzbd";
            SABNZBD_URL = networkingLib.mkLocalUrl "sabnzbd";
            SABNZBD_CATEGORY = "books";
            SABNZBD_CATEGORY_AUDIOBOOK = "audiobooks";
            PROWLARR_USENET_ACTION = "move";
          };
          environmentFiles = [ config.sops.secrets."data-library/shelfmark.env".path ];
          volumes = [
            (containerLib.mkMappedVolumeForUser "${storeRoot}/shelfmark/config" "/config")
            (containerLib.mkMappedVolumeForUserMedia externalStoreRoot "/data")
          ];
          publishPorts = [ "127.0.0.1:${portsCfg.shelfmark.portStr}:8084" ];
          inherit networks;
        };

        unitConfig = afterDownloaders;
      };

      cwa = {
        wantsCaddy = true;
        wantsAuthelia = true;
        useGlobalContainers = true;
        storageMounts = [
          storageLib.store
          (storageLib.externalDataset "data-library")
        ];
        usernsAuto = {
          enable = true;
          size = containerLib.containerIds.uid + 500;
        };

        containerConfig = {
          environments = defaultEnvs // {
            inherit (containerLib.containerIds) PUID PGID;
          };
          environmentFiles = [ config.sops.secrets."data-library/calibre_web_automated.env".path ];
          volumes = [
            (mkMappedVolumeForCwa {
              hostPath = "${storeRoot}/cwa/config";
              containerPath = "/config";
              hostGroup = config.users.groups.${config.users.users.user.group}.gid;
            })
            (mkMappedVolumeForCwa {
              hostPath = "${externalStoreRoot}/media/books";
              containerPath = "/calibre-library";
              hostGroup = config.users.groups.media.gid;
            })
            (mkMappedVolumeForCwa {
              hostPath = "${externalStoreRoot}/ingest/books";
              containerPath = "/cwa-book-ingest";
              hostGroup = config.users.groups.media.gid;
            })
          ];
          publishPorts = [ "127.0.0.1:${portsCfg.cwa.portStr}:8083" ];
          inherit networks;
        };
      };
    };
  };
}
