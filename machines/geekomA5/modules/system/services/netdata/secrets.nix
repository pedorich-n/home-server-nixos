{
  config,
  pkgs,
  lib,
  networkingLib,
  ...
}:
let
  metricsBaseUrl = config.custom.services.caddy.metrics.host;
  portsCfg = config.custom.networking.ports.tcp;

  prometheusOverrides = {
    rustic-exporter = {
      selector = {
        allow = [
          "rustic_repository_snapshot_count"
          "rustic_repository_latest_snapshot_timestamp"
          "rustic_repository_latest_snapshot_size_bytes"
          "rustic_repository_latest_snapshot_backup_duration_seconds"
        ];
      };
      relabeling = [
        {
          match = "rustic_repository_latest_*";
          metric_relabel_configs = [
            {
              regex = "snapshot_id";
              action = "labeldrop";
            }
          ];
        }
      ];
    };
  };

  localPrometheusEndpoints = lib.mapAttrsToList (
    name: _route:
    (lib.recursiveUpdate {
      name = lib.replaceString "-" "_" name;
      url = "${metricsBaseUrl}/${name}";
      autodetection_retry = 60;
    } (prometheusOverrides.${name} or { }))
  ) config.custom.services.caddy.metrics.routes;
in
{
  sops.templates = {
    "netdata/health_alarm_notify.conf" = {
      owner = config.services.netdata.user;
      group = config.services.netdata.group;
      restartUnits = [
        config.systemd.services.netdata.name
      ];
      content = ''
        SEND_TELEGRAM="YES"
        TELEGRAM_BOT_TOKEN="${config.sops.placeholder."netdata/notifications/telegram/bot_token"}"
        DEFAULT_RECIPIENT_TELEGRAM="${config.sops.placeholder."netdata/notifications/telegram/recipient"}"
      '';
    };

    "netdata/prometheus.conf" = {
      owner = config.services.netdata.user;
      group = config.services.netdata.group;
      restartUnits = [
        config.systemd.services.netdata.name
      ];
      # See https://learn.netdata.cloud/docs/collecting-metrics/generic-collecting-metrics/prometheus-endpoint#options
      file = pkgs.writers.writeYAML "netdata-prometheus.conf" {
        jobs = lib.lists.flatten [
          localPrometheusEndpoints
          (lib.optional config.services.tailscale.enable {
            # See https://tailscale.com/docs/reference/tailscale-client-metrics
            name = "tailscale";
            url = "http://100.100.100.100/metrics";
          })
        ];
      };
    };

    "netdata/httpcheck.conf" = {
      owner = config.services.netdata.user;
      group = config.services.netdata.group;
      restartUnits = [
        config.systemd.services.netdata.name
      ];
      # See https://learn.netdata.cloud/docs/collecting-metrics/collectors/synthetic-testing/http-endpoints#options
      file = pkgs.writers.writeYAML "netdata-httpcheck.conf" {
        update_every = 30;
        autodetection_retry = 15;
        jobs = [
          # keep-sorted start block=yes
          {
            name = "Airtrail";
            url = "${networkingLib.mkLocalUrl "airtrail"}/api/ping";
          }
          {
            name = "Audiobookshelf";
            url = "${networkingLib.mkLocalUrl "audiobookshelf"}/healthcheck";
          }
          {
            name = "Authelia";
            url = "${networkingLib.mkLocalUrl "authelia"}/api/health";
          }
          {
            name = "Calibre";
            url = "${networkingLib.mkLocalUrl "calibre"}/health";
          }
          {
            name = "Forgejo";
            url = "${networkingLib.mkLocalUrl "git"}/api/healthz";
          }
          {
            name = "Gluetun";
            url = "http://127.0.0.1:${portsCfg.gluetun-health.portStr}";
          }
          {
            name = "Grist";
            url = "${networkingLib.mkLocalUrl "grist"}/status";
          }
          {
            name = "HomeAssistant";
            url = "${networkingLib.mkLocalUrl "homeassistant"}/api/"; # Trailing slash is important!
            headers = {
              Authorization = "Bearer ${config.sops.placeholder."homeassistant/api/key"}";
            };
          }
          {
            name = "Immich";
            url = "${networkingLib.mkLocalUrl "immich"}/api/server/ping";
          }
          {
            name = "Jellyfin";
            url = "${networkingLib.mkLocalUrl "jellyfin"}/health";
          }
          {
            name = "Koito";
            url = "${networkingLib.mkLocalUrl "koito"}/apis/web/v1/health";
          }
          {
            name = "LLDAP";
            url = "${networkingLib.mkLocalUrl "lldap"}/health";
          }
          {
            name = "Librechat";
            url = "${networkingLib.mkLocalUrl "chat"}/health";
          }
          {
            name = "Lidarr";
            url = "${networkingLib.mkLocalUrl "lidarr"}/ping";
          }
          {
            name = "Mousehole";
            url = "${networkingLib.mkLocalUrl "mousehole"}/health";
          }
          {
            name = "MultiScrobbler";
            url = "${networkingLib.mkLocalUrl "multiscrobbler"}/api/health";
          }
          {
            name = "N8N";
            url = "${networkingLib.mkLocalUrl "n8n"}/healthz";
          }
          {
            name = "OliveTin";
            url = "${networkingLib.mkLocalUrl "olivetin"}/readyz";
          }
          {
            name = "Papra";
            url = "${networkingLib.mkLocalUrl "papra"}/api/health";
          }
          {
            name = "Prowlarr";
            url = "${networkingLib.mkLocalUrl "prowlarr"}/ping";
          }
          {
            name = "Radarr";
            url = "${networkingLib.mkLocalUrl "radarr"}/ping";
          }
          {
            name = "Radicale";
            url = "${networkingLib.mkLocalUrl "radicale"}/.web/";
          }
          {
            name = "Recyclarr";
            url = "http://127.0.0.1:${portsCfg.recyclarr-management.portStr}/livez";
          }
          {
            name = "SABnzbd";
            url = "${networkingLib.mkLocalUrl "sabnzbd"}/api?mode=version";
          }
          {
            name = "Safebucket";
            url = "${networkingLib.mkUrl "safebucket"}/config.json";
          }
          {
            name = "Shelfmark";
            url = "${networkingLib.mkLocalUrl "shelfmark"}/api/health";
          }
          {
            name = "Sonarr";
            url = "${networkingLib.mkLocalUrl "sonarr"}/ping";
          }
          {
            name = "Trawl";
            url = "${networkingLib.mkLocalUrl "trawl"}/health";
          }
          {
            name = "Trek";
            url = "${networkingLib.mkLocalUrl "trek"}/api/health";
          }
          {
            name = "qBittorrent";
            url = "${networkingLib.mkLocalUrl "qbittorrent"}/api/v2/app/buildInfo";
          }
          # keep-sorted end
          # Zigbee2MQTT doesn't have any meaningful healthcheck endpoints
        ];
      };
    };
  };
}
