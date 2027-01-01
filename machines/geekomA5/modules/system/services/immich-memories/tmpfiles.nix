{
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "immich-memories";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    # keep-sorted start
    "" # storeRoot itself
    "config"
    "output"
    # keep-sorted end
  ];
in
{
  systemd.tmpfiles.settings."90-immich-memories-create" = tmpfilesLib.createFoldersUsingDefaultRule foldersToCreate;
}
