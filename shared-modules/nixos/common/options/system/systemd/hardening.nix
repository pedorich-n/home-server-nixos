{
  lib,
  ...
}:
{
  options.systemd.services = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule (
        {
          config,
          ...
        }:
        let
          cfg = config.hardening;
        in
        {
          options.hardening = {
            enable = lib.mkEnableOption "baseline hardening for this service";

            dynamicUser = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = ''
                Run the unit under a transient user. Implies `PrivateUsers` and `RemoveIPC`.
                Do not combine with `User`/`Group`.
              '';
            };
          };

          config.serviceConfig = lib.mkIf cfg.enable (
            lib.mkMerge [
              {
                # keep-sorted start block=yes
                AmbientCapabilities = lib.mkDefault [ ];
                CapabilityBoundingSet = lib.mkDefault "";
                LockPersonality = lib.mkDefault true;
                MemoryDenyWriteExecute = lib.mkDefault true;
                NoNewPrivileges = lib.mkDefault true;
                PrivateDevices = lib.mkDefault true;
                PrivateTmp = lib.mkDefault true;
                ProtectClock = lib.mkDefault true;
                ProtectControlGroups = lib.mkDefault true;
                ProtectHome = lib.mkDefault true;
                ProtectHostname = lib.mkDefault true;
                ProtectKernelLogs = lib.mkDefault true;
                ProtectKernelModules = lib.mkDefault true;
                ProtectKernelTunables = lib.mkDefault true;
                ProtectProc = lib.mkDefault "invisible";
                ProtectSystem = lib.mkDefault "strict";
                RestrictAddressFamilies = lib.mkDefault [
                  "AF_INET"
                  "AF_INET6"
                  "AF_UNIX"
                ];
                RestrictNamespaces = lib.mkDefault true;
                RestrictRealtime = lib.mkDefault true;
                RestrictSUIDSGID = lib.mkDefault true;
                SystemCallArchitectures = lib.mkDefault "native";
                SystemCallFilter = lib.mkDefault [
                  "@system-service"
                  "~@privileged"
                ];
                # keep-sorted end
              }
              (lib.mkIf cfg.dynamicUser {
                DynamicUser = lib.mkDefault true;
                PrivateUsers = lib.mkDefault true;
                RemoveIPC = lib.mkDefault true;
              })
            ]
          );
        }
      )
    );
  };
}
