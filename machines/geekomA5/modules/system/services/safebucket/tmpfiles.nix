{
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "safebucket";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    # keep-sorted start
    "" # storeRoot itself
    "activity"
    "activity/store"
    "db"
    "notifications"
    # keep-sorted end
  ];
in
{
  systemd.tmpfiles.settings."90-safebucket-create" = tmpfilesLib.createFoldersUsingDefaultRule foldersToCreate;
}
