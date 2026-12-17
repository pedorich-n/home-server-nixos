{
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "immich";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    # keep-sorted start
    "" # storeRoot itself
    "cache"
    "cache/profile"
    "cache/thumbnails"
    "machine-learning"
    "machine-learning/model-cache"
    "postgresql"
    "redis"
    # keep-sorted end
  ];
in
{
  systemd.tmpfiles.settings."90-immich-create" = tmpfilesLib.createFoldersUsingDefaultRule foldersToCreate;
}
