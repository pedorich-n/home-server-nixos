{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.custom.systemd.on-failure-notify;

  unitName = "on-failure-notify@";

  # Nix implementation from https://discourse.nixos.org/t/how-to-use-toplevel-overrides-for-systemd/12501/4
  systemdOverrides =
    let
      mkOverride =
        { unitType, priority }:
        pkgs.writeTextDir "etc/systemd/system/${unitType}.d/${lib.fixedWidthNumber 2 priority}-on-failure-notify.conf" ''
          [Unit]
          OnFailure=${unitName}%n.service
        '';
    in
    (map mkOverride cfg.enableForUnits)
    ++ [
      # Shadow the type-wide drop-in for the notifier itself, so a failing notifier can never trigger another copy of itself.
      (pkgs.writeTextDir "etc/systemd/system/${unitName}.service.d/50-on-failure-notify.conf" "")
    ];

  overrideUnitType =
    with lib;
    types.submodule {
      options = {
        unitType = mkOption {
          type = types.str;
          example = "service";
          description = "Systemd unit type to attach the OnFailure drop-in to.";
        };

        priority = mkOption {
          type = types.ints.between 0 100;
          default = 50;
        };
      };
    };
in
{
  options = {
    custom.systemd.on-failure-notify = {
      enable = lib.mkEnableOption "Systemd On Failure Notify" // {
        description = ''
          If systemd units fail, this service gets triggered and notifies the targets using the Apprise app.
          This modules utilizes what's called "Systemd Top-Level Drop-In Override"
          to add `OnFailure` override to all units of the specified type(s) without modifying their Nix definition.
        '';
      };

      package = lib.mkPackageOption pkgs "systemd-onfailure-notify" { };

      enableForUnits = lib.mkOption {
        type = lib.types.listOf overrideUnitType;
      };

      appriseConfigPath = lib.mkOption {
        type = lib.types.path;
      };
    };
  };

  config = lib.mkIf cfg.enable {
    systemd = {
      packages = systemdOverrides;

      services."${unitName}" = {
        description = "Sends a notification on Systemd service failures";
        onFailure = lib.mkForce [ ];

        unitConfig = {
          # Don't pull in sysinit/basic.target (and their dependencies), otherwise this can stall boot process
          DefaultDependencies = false;
          StartLimitIntervalSec = "5m";
          StartLimitBurst = 1;
          ConditionFileNotEmpty = cfg.appriseConfigPath;
        };

        serviceConfig = {
          ExecStart = "${lib.getExe cfg.package} --apprise-config ${cfg.appriseConfigPath} --unit %I";
          Type = "oneshot";
          # Bound the notification attempt so a hanging apprise call cannot leave a job pending forever.
          TimeoutStartSec = "30s";
          Slice = "system.slice";
          PrivateTmp = true;
          UMask = "0077";
        };
      };
    };
  };

}
