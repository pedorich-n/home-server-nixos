{
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "librechat";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    # keep-sorted start
    "" # storeRoot itself
    "mongodb"
    "postgresql"
    "server"
    "server/images"
    "server/logs"
    "server/uploads"
    # keep-sorted end
  ];
in
{
  systemd.tmpfiles.settings."90-librechat-create" = tmpfilesLib.createFoldersUsingDefaultRule foldersToCreate;
}
