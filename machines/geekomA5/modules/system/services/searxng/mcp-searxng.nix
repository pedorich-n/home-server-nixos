{
  config,
  networkingLib,
  lib,
  pkgs-unstable,
  ...
}:
let
  portsCfg = config.custom.networking.ports.tcp.searxng-mcp;
in
{

  custom = {
    networking.ports.tcp.searxng-mcp = {
      port = 30501;
      openFirewall = false;
    };
  };

  systemd.services.mcp-searxng = {
    description = "SearXNG MCP server (streamable HTTP)";
    after = [
      "network.target"
      "searxng.service"
    ];
    wantedBy = [ "multi-user.target" ];

    environment = {
      SEARXNG_URL = networkingLib.mkLocalUrl "searxng";
      MCP_HTTP_HOST = "127.0.0.1";
      MCP_HTTP_PORT = portsCfg.portStr;

    };

    serviceConfig = {
      ExecStart = lib.getExe pkgs-unstable.mcp-searxng;
      Restart = "on-failure";
      RestartSec = 5;

      MemoryDenyWriteExecute = false; # Node.js JIT
      RestrictAddressFamilies = [
        "AF_INET"
        "AF_INET6"
      ];
      UMask = "0077";
    };

    hardening = {
      enable = true;
      dynamicUser = true;
    };
  };

}
