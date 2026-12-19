{
  config,
  pkgs,
  ...
}:
{
  networking.firewall.trustedInterfaces = [
    config.services.netbird.clients.default.interface
  ];

  systemd.services.netbird.enableStrictShellChecks = false; # pre-start script contains shellcheck warnings

  services.netbird = {
    enable = true;
    package = pkgs.netbird;

    clients.default = {
      hardened = true;

      environment = {
        NB_DISABLE_SSH_CONFIG = "true";
      };

      login = {
        enable = true;
        setupKeyFile = config.sops.secrets."netbird/setup_key".path;
      };
    };
  };
}
