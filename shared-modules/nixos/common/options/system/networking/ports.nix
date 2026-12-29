{
  lib,
  config,
  ...
}:
let
  cfg = config.custom.networking.ports;

  portItemSubmodule =
    with lib;
    types.submodule (
      { config, ... }:
      {
        options = {
          port = mkOption {
            type = types.port;
          };
          portStr = mkOption {
            type = types.nonEmptyStr;
            readOnly = true;
          };
          loopbackAddr = mkOption {
            type = types.nonEmptyStr;
            readOnly = true;
          };
          loopbackUrl = mkOption {
            type = types.nonEmptyStr;
            readOnly = true;
          };
          openFirewall = mkOption {
            type = types.bool;
            default = false;
          };
        };

        config = {
          portStr = toString config.port;
          loopbackAddr = "127.0.0.1:${config.portStr}";
          loopbackUrl = "http://${config.loopbackAddr}";
        };
      }
    );

  getFirewallPorts =
    ports:
    lib.pipe ports [
      builtins.attrValues
      (builtins.filter (item: item.openFirewall))
      (builtins.map (item: item.port))
    ];

  assertUniquePorts =
    ports:
    let
      groupedByPort = lib.foldlAttrs (
        acc: name: item:
        acc // { ${item.portStr} = (acc.${item.portStr} or [ ]) ++ [ name ]; }
      ) { } ports;

      mkErrorMsg = port: names: "Multiple definitions are trying to bind to port ${port}: ${builtins.concatStringsSep ", " names}";
      assertions = lib.mapAttrsToList (port: names: {
        assertion = (builtins.length names) == 1;
        message = mkErrorMsg port names;
      }) groupedByPort;
    in
    assertions;
in
{
  options = with lib; {
    custom.networking.ports = {
      tcp = mkOption {
        type = types.attrsOf portItemSubmodule;
        default = { };
      };

      udp = mkOption {
        type = types.attrsOf portItemSubmodule;
        default = { };
      };
    };
  };

  config = {
    assertions = (assertUniquePorts cfg.tcp) ++ (assertUniquePorts cfg.udp);

    networking.firewall = {
      allowedTCPPorts = getFirewallPorts cfg.tcp;
      allowedUDPPorts = getFirewallPorts cfg.udp;
    };
  };
}
