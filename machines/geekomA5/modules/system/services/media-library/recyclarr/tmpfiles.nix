{
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "media-library/recyclarr";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    # keep-sorted start
    "" # storeRoot itself
    "data"
    "state"
    # keep-sorted end
  ];
in
{
  systemd.tmpfiles.settings."90-recyclarr-create" = tmpfilesLib.createFoldersUsingDefaultRule foldersToCreate;
}
