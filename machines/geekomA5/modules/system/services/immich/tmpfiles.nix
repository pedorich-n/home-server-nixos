{
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "immich";
  externalRoot = storageLib.externalDataset "immich-library";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    # keep-sorted start
    "" # storeRoot itself
    "cache"
    "cache/profile"
    "cache/server"
    "cache/thumbnails"
    "machine-learning"
    "machine-learning/model-cache"
    "postgresql"
    "redis"
    # keep-sorted end
  ];
in
{
  systemd.tmpfiles.settings = {
    "90-immich-create" = tmpfilesLib.createFoldersUsingDefaultRule foldersToCreate;
    "91-immich-library-set" = {
      "${externalRoot}" = {
        "z" = tmpfilesLib.mkDefaultTmpDirectory "";
      };
    };
  };
}
