{
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "grist";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    "" # storeRoot itself
    "persist"
  ];
in
{
  systemd.tmpfiles.settings."90-grist-create" = tmpfilesLib.createFoldersUsingDefaultRule foldersToCreate;
}
