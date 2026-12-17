{
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "music-history";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    # keep-sorted start
    "" # storeRoot itself
    "koito"
    "koito/config"
    "koito/import"
    "multi-scrobbler"
    "multi-scrobbler/config"
    # keep-sorted end
  ];
in
{
  systemd.tmpfiles.settings."90-music-history-create" = tmpfilesLib.createFoldersUsingDefaultRule foldersToCreate;
}
