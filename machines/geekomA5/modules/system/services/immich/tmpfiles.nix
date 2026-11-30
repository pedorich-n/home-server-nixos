{
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "immich";
  # externalRoot = storageLib.externalDataset "immich-library";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    "cache/thumbnails"
    "cache/profile"

    "machine-learning/model-cache"

    "postgresql"

    "redis"
  ];

  foldersToSetPermissions = [
    storeRoot
    # externalRoot
  ];
in
{
  systemd.tmpfiles.settings = {
    "90-immich-create" = tmpfilesLib.createFoldersUsingDefaultRule foldersToCreate;
    "91-immich-set" = tmpfilesLib.setPermissionsUsingDefaultRule foldersToSetPermissions;
  };
}
