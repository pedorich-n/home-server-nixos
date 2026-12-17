{
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "trek";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    # keep-sorted start
    "" # storeRoot itself
    "data"
    "uploads"
    # keep-sorted end
  ];
in
{
  systemd.tmpfiles.settings."90-trek-create" = tmpfilesLib.createFoldersUsingDefaultRule foldersToCreate;
}
