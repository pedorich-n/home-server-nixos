{
  config,
  lib,
  storageLib,
  ...
}:
let
  dbBackupFolder = storageLib.storePath "immich/db-backup";
  externalLibraryRoot = storageLib.externalDataset "immich-library";
in
{
  #NOTE - See also global config at
  #LINK - machines/geekomA5/modules/system/services/restic/restic.nix
  services.restic.backups = {
    immich = {
      paths = [
        "${externalLibraryRoot}/upload" # Original assets
        "${externalLibraryRoot}/library" # Organized assets
        (storageLib.storePath "immich/cache/thumbnails") # Thumbnails also include facial recognition, so it's better to keep it
        (storageLib.storePath "immich/cache/profile") # Profile pictures
        dbBackupFolder # DB backup
      ];

      pruneOpts = [
        "--keep-daily 14"
        "--keep-weekly 4"
        "--keep-monthly 12"
      ];

      # NOTE: https://immich.app/docs/administration/backup-and-restore/
      backupPrepareCommand = ''
        mkdir -p ${dbBackupFolder}
        set -o allexport; source ${config.sops.secrets."immich/postgresql.env".path}; set +o allexport

        ${lib.getExe config.virtualisation.podman.package} exec --tty immich-postgresql \
        pg_dumpall --username ''${POSTGRES_USER} --clean --if-exists > "${dbBackupFolder}/backup.sql"
      '';

      backupCleanupCommand = ''
        rm -r ${dbBackupFolder}
      '';
    };
  };
}
