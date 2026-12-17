{
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "trawl";

  foldersToCreate = [
    storeRoot
  ];
in
{
  systemd.tmpfiles.settings."90-trawl-create" = tmpfilesLib.createFoldersUsingDefaultRule foldersToCreate;
}
