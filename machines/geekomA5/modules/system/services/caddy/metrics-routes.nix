{
  config,
  lib,
  ...
}:
let
  portsCfg = config.custom.networking.ports.tcp;
  cfg = config.custom.services.caddy.metrics;

  host = "http://127.0.0.1:${portsCfg.caddy-metrics.portStr}";
in
{
  options.custom.services.caddy.metrics = {
    host = lib.mkOption {
      type = lib.types.str;
      default = host;
      description = "Host (including port) to serve Caddy metrics on, e.g. http://127.0.0.1:9200";
    };

    routes = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            url = lib.mkOption {
              type = lib.types.str;
              description = "Backend base URL, e.g. http://127.0.0.1:8081";
            };
            metricsPath = lib.mkOption {
              type = lib.types.str;
              default = "/metrics";
              description = "Path on the backend to proxy to";
            };
          };
        }
      );
      default = { };
      description = "Reverse proxy routes served on the Caddy metrics virtual host (${host})";
    };
  };

  config = lib.mkIf (cfg.routes != { }) {
    services.caddy.virtualHosts."${cfg.host}" = {
      listenAddresses = [ "127.0.0.1" ];
      logFormat = null; # Disable access logs for metrics host
      extraConfig = lib.concatLines (
        lib.mapAttrsToList (name: route: ''
          handle /${name} {
            rewrite * ${route.metricsPath}
            reverse_proxy ${route.url}
          }
        '') cfg.routes
      );
    };
  };
}
