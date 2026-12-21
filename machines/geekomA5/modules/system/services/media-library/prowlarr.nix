{
  inputs,
  config,
  systemdLib,
  lib,
  pkgs-unstable,
  storageLib,
  ...
}:
let
  portsCfg = config.custom.networking.ports.tcp.prowlarr;
  customCaBundle = "/var/lib/prowlarr/ca-bundle.pem";
in
{
  disabledModules = [ "services/misc/servarr/prowlarr.nix" ];
  imports = [ "${inputs.nixpkgs-unstable}/nixos/modules/services/misc/servarr/prowlarr.nix" ];

  custom = {
    networking.ports.tcp.prowlarr = {
      port = 31000;
      openFirewall = false;
    };

    services.caddy.hosts.prowlarr = {
      upstream = "http://127.0.0.1:${portsCfg.portStr}";
      auth = {
        policy = "admins";
      };
      routes = [
        {
          matcher = "@api";
          auth = null;
        }
        {
          matcher = "@api_download";
          auth = null;
        }
        {
          path = "/ping";
          auth = null;
        }
      ];
      # Bypass API calls
      extraConfig = ''
        @api path */api* /api*
        @api_download {
          path */download
          expression {http.request.uri.query}.matches("(?i)(^|&)apikey=")
        }
      '';
    };
  };

  systemd = {
    services.prowlarr = {
      unitConfig = lib.mkMerge [
        (systemdLib.wantsAfter [
          config.systemd.services.sabnzbd.name
          "qbittorrent.service"
          "trawl.service"
        ])
        (systemdLib.writableMountConditions [ storageLib.store ])
      ];

      preStart = ''
        bundle=${customCaBundle}
        trawlCa=/mnt/store/trawl/proxy-ca/ca.crt
        if [ -f "$trawlCa" ]; then
          cat /etc/ssl/certs/ca-certificates.crt "$trawlCa" > "$bundle"
        else
          # First activation: Trawl hasn't generated its CA yet.
          cp /etc/ssl/certs/ca-certificates.crt "$bundle"
        fi
        chmod 0644 "$bundle"
      '';

      environment.SSL_CERT_FILE = customCaBundle;
    };

    # See https://github.com/NixOS/nixpkgs/issues/549165
    tmpfiles.settings."10-prowlarr" = lib.mkForce {
      ${config.services.prowlarr.dataDir}.d = {
        user = "-";
        group = "-";
        mode = "0700";
      };
    };
  };

  services.prowlarr = {
    enable = true;
    package = pkgs-unstable.prowlarr;
    dataDir = storageLib.storePath "media-library/prowlarr";

    environmentFiles = [
      config.sops.secrets."media-library/prowlarr.env".path
    ];

    settings = {
      app = {
        instanceName = "Prowlarr";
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
        bindAddress = "127.0.0.1";
        port = portsCfg.port;
        enableSsl = false;
      };
    };
  };
}
