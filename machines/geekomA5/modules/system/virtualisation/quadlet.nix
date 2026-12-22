{
  config,
  lib,
  systemdLib,
  ...
}:
let
  autheliaRef = config.systemd.services.authelia-main.name;
  caddyRef = config.systemd.services.caddy.name;

  mkImage =
    name: useDigest:
    let
      container = config.custom.managed-files.containers.${name} or (throw "Can't find container info for '${name}'");
      digest = lib.throwIf (container.digest == null) "useDigest requires a digest for '${name}'" container.digest;
      version = if useDigest then "@${digest}" else ":${container.version}";
    in
    "${container.registry}/${container.image}${version}";
in
{
  options = {
    # See https://discourse.nixos.org/t/how-can-i-configure-default-values-lib-mkdefault-for-options-in-a-submodule-option/42100/3
    # See https://github.com/NixOS/nixpkgs/issues/24653#issuecomment-292684727
    virtualisation.quadlet.containers = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule (
          { name, config, ... }:
          {
            options = {
              wantsAuthelia = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = "Add a soft dependency (`Wants=`, `After=`) on Authelia.";
              };
              wantsCaddy = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = "Add a soft dependency (`Wants=`, `After=`) on Caddy.";
              };
              useGlobalContainers = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = "Take the image from `managed-files/containers.toml` instead of setting it by hand.";
              };
              useDigest = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = "Pin the image by digest instead of by version tag. Only used with `useGlobalContainers`.";
              };
              usernsAuto = {
                enable = lib.mkEnableOption "userns=auto";

                size = lib.mkOption {
                  type = lib.types.nullOr lib.types.numbers.positive;
                  default = null;
                  description = "Number of UIDs/GIDs to reserve for the private namespace; podman picks a size when null.";
                };
              };
              storageMounts = lib.mkOption {
                type = lib.types.listOf lib.types.nonEmptyStr;
                default = [ ];
                description = "Mount points that must be mounted and writable for this container to start.";
              };
            };

            config = lib.mkMerge [
              {
                containerConfig = {
                  stopTimeout = lib.mkDefault 30;
                  noNewPrivileges = lib.mkDefault true;
                };

                serviceConfig = {
                  Restart = lib.mkDefault "on-failure";
                  RestartSec = lib.mkDefault "10s";
                  TimeoutStopSec = lib.mkDefault 60;
                  TimeoutStartSec = lib.mkDefault 900;
                  SuccessExitStatus = [
                    143 # container shut down gracefully after receiving a SIGTERM
                  ];
                };

                unitConfig = {
                  # The default 10s window never trips, because starting a podman container alone takes longer. Without this the unit restarts forever.
                  StartLimitIntervalSec = lib.mkDefault "1h";
                  StartLimitBurst = lib.mkDefault 5;
                };
              }

              (lib.mkIf (config.storageMounts != [ ]) {
                unitConfig = systemdLib.writableMountConditions config.storageMounts;
              })

              (lib.mkIf config.useGlobalContainers {
                containerConfig.image = mkImage name config.useDigest;
              })

              (lib.mkIf config.wantsAuthelia {
                unitConfig = systemdLib.wantsAfter [ autheliaRef ];
              })

              (lib.mkIf config.wantsCaddy {
                unitConfig = systemdLib.wantsAfter [ caddyRef ];
              })

              (lib.mkIf config.usernsAuto.enable {
                containerConfig.userns = "auto" + (lib.optionalString (config.usernsAuto.size != null) ":size=${toString config.usernsAuto.size}");
              })
            ];
          }
        )
      );
    };
  };

  config = {
    virtualisation.quadlet.autoEscape = true;
  };
}
