{
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "music-history";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    "multi-scrobbler/config"

    "koito/config"
  ];

  foldersToSetPermissions = [
    storeRoot
  ];
in
{
  systemd.tmpfiles.settings = {
    "90-music-history-create" = tmpfilesLib.createFoldersUsingDefaultRule foldersToCreate;
    "91-music-history-set" = tmpfilesLib.setPermissionsUsingDefaultRule foldersToSetPermissions;
  };
}
