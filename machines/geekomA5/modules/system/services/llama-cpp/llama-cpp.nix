{
  inputs,
  config,
  pkgs-unstable,
  storageLib,
  systemdLib,
  ...
}:
let
  portsCfg = config.custom.networking.ports.tcp.llama-cpp;
  modelsDir = storageLib.storePath "llama-cpp/models";
  modelFile = "${modelsDir}/Qwen3.5-9B-Q4_K_M.gguf";
in
{
  disabledModules = [ "services/misc/llama-cpp.nix" ];
  imports = [ "${inputs.nixpkgs-unstable}/nixos/modules/services/misc/llama-cpp.nix" ];

  custom.networking.ports.tcp.llama-cpp = {
    port = 30110;
    openFirewall = false;
  };

  networking.firewall.interfaces."podman+" = {
    # n8n reaches the host through host.containers.internal.
    allowedTCPPorts = [ portsCfg.port ];
  };

  services.llama-cpp = {
    enable = true;
    package = pkgs-unstable.llama-cpp;

    settings = {
      host = "0.0.0.0";
      port = portsCfg.port;

      model = modelFile;

      ctx-size = 8192;
      threads = 8;
      parallel = 1;
      jinja = true;
      reasoning = "off";
      cache-ram = 0;
      no-ui = true;
    };
  };

  systemd.services.llama-cpp = {
    unitConfig = systemdLib.writableMountConditions [ storageLib.store ];

    serviceConfig = {
      MemoryMax = "10G";
      Nice = 10;
      CPUWeight = 50;
    };
  };
}
