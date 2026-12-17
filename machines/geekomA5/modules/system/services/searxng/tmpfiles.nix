{
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "searxng";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    # keep-sorted start
    "" # storeRoot itself
    "config"
    "data"
    # keep-sorted end
  ];
in
{
  systemd.tmpfiles.settings."90-searxng-create" = tmpfilesLib.createFoldersUsingDefaultRule foldersToCreate;
}
