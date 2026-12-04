{
  config,
  pkgs-unstable,
  storageLib,
  ...
}:
let
  portsCfg = config.custom.networking.ports.tcp.ollama;
  stateDir = "/var/lib/private/ollama";
in
{
  custom.networking.ports.tcp.ollama = {
    port = 32500;
    openFirewall = false;
  };

  networking.firewall.interfaces."podman+" = {
    # n8n reaches the host through host.containers.internal.
    allowedTCPPorts = [ portsCfg.port ];
  };

  services.ollama = {
    enable = true;
    package = pkgs-unstable.ollama-cpu;

    host = "0.0.0.0";
    port = portsCfg.port;

    loadModels = [
      "hf.co/unsloth/Qwen3.5-9B-GGUF:Q4_K_M"
    ];
    syncModels = true;

    environmentVariables = {
      OLLAMA_CONTEXT_LENGTH = "8192";
      OLLAMA_NUM_PARALLEL = "1";
      OLLAMA_KEEP_ALIVE = "30m";
    };
  };

  systemd = {
    # Same trick as Prowlarr: the store path is bind-mounted over the DynamicUser
    # state directory, so systemd's StateDirectory ownership applies to the store.
    mounts = [
      {
        what = storageLib.storePath "ollama";
        where = stateDir;
        options = "bind";
        wantedBy = [ "local-fs.target" ];
      }
    ];

    services = {
      ollama = {
        unitConfig.RequiresMountsFor = [ stateDir ];

        serviceConfig = {
          MemoryMax = "10G";
          Nice = 10;
          CPUWeight = 50;
        };
      };

      ollama-model-loader = {
        enableStrictShellChecks = false; # pre-start script contains shellcheck errors
        unitConfig.RequiresMountsFor = [ stateDir ];
      };
    };
  };
}
