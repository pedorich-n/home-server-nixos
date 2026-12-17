{
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "airtrail";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    # keep-sorted start
    "" # storeRoot itself
    "postgresql"
    "server"
    "server/uploads"
    # keep-sorted end
  ];
in
{
  systemd.tmpfiles.settings."90-airtrail-create" = tmpfilesLib.createFoldersUsingDefaultRule foldersToCreate;
}
