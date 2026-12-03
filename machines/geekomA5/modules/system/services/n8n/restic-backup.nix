{
  config,
  lib,
  pkgs,
  storageLib,
  ...
}:
let
  dataFolder = "${storageLib.storePath "n8n"}/home/.n8n";
  backupFolder = "${dataFolder}/backup";
in
{
  #NOTE - See also global config at
  #LINK - machines/geekomA5/modules/system/services/restic/restic.nix
  services.restic.backups = {
    n8n = {
      paths = [
        backupFolder
      ];

      pruneOpts = [
        "--keep-daily 14"
        "--keep-weekly 4"
        "--keep-monthly 3"
      ];

      backupPrepareCommand = lib.getExe (
        pkgs.writeShellApplication {
          name = "n8n-backup-prepare";

          runtimeInputs = [
            config.virtualisation.podman.package
            pkgs.coreutils
          ];
          text = ''
            podman exec --user 1000:1000 n8n mkdir -p /home/node/.n8n/backup
            podman exec --user 1000:1000 n8n n8n export:entities --outputDir=/home/node/.n8n/backup

            cp "${dataFolder}/config" "${backupFolder}/config"
          '';
        }
      );

      backupCleanupCommand = ''
        rm -r "${backupFolder}"
      '';
    };
  };
}
