{
  config,
  lib,
  pkgs-unstable,
  ...
}:
{
  # The nixpkgs module generates one `cloudflared-tunnel-<name>` service per tunnel.
  systemd.services = lib.mapAttrs' (
    name: _:
    lib.nameValuePair "cloudflared-tunnel-${name}" {
      hardening.enable = true;

      serviceConfig = {
        # Normally the tunnels consume less than 100Mb, but these are exposed to the internet, so to be safe I'll limit their RAM
        MemoryHigh = "384M";
        MemoryMax = "512M";
        OOMPolicy = "kill";
        RestartSec = "5s";
      };
    }
  ) config.services.cloudflared.tunnels;

  services.cloudflared = {
    enable = true;
    package = pkgs-unstable.cloudflared;

    tunnels = {
      #LINK - terraform/cloudflare/tunnels.tf
      #LINK - terraform/cloudflare/credentials.tf
      "2baf7b93-3b0f-4f3f-ac47-e8a91ec9a290" = {
        credentialsFile = config.sops.secrets."cloudflared/n8n_tunnel_credentials".path;
        default = "http_status:403";
      };

      #LINK - terraform/cloudflare/tunnels.tf
      #LINK - terraform/cloudflare/credentials.tf
      "730b50ac-035d-44e5-8b25-0c1c1e42ccac" = {
        credentialsFile = config.sops.secrets."cloudflared/safebucket_tunnel_credentials".path;
        default = "http_status:403";
      };

      #LINK - terraform/cloudflare/tunnels.tf
      #LINK - terraform/cloudflare/credentials.tf
      "91fbdfcd-dc19-4440-bad4-2d1accdf4464" = {
        credentialsFile = config.sops.secrets."cloudflared/searxng_mcp_tunnel_credentials".path;
        default = "http_status:403";
      };
    };
  };
}
