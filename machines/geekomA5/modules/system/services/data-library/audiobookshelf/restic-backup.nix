{
  storageLib,
  ...
}:
{
  #NOTE - See also global config at
  #LINK - machines/geekomA5/modules/system/services/restic/restic.nix
  services.restic.backups = {
    audiobookshelf = {
      paths = [
        (storageLib.storePath "data-library/audiobookshelf/config/absdatabase.sqlite")
        (storageLib.storePath "data-library/audiobookshelf/metadata/authors")
        (storageLib.storePath "data-library/audiobookshelf/metadata/items")
      ];

      pruneOpts = [
        "--keep-daily 14"
        "--keep-weekly 4"
        "--keep-monthly 3"
      ];
    };
  };
}
