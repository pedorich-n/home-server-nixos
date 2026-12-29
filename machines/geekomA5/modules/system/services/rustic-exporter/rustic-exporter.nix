{
  config,
  ...
}:
let
  portsCfg = config.custom.networking.ports.tcp.rustic-exporter;
in
{
  custom = {
    networking.ports.tcp.rustic-exporter = {
      port = 33100;
      openFirewall = false;
    };

    services = {
      caddy.metrics.routes = {
        rustic-exporter = {
          url = portsCfg.loopbackUrl;
        };
      };

    };
  };

  services.rustic-exporter = {
    enable = true;

    arguments = {
      inherit (portsCfg) port;
    };

    configFile = config.sops.templates."rustic-exporter/config.toml".path;
  };
}
