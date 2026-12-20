{
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "media-library/recyclarr";
in
{
  systemd.tmpfiles.settings."90-recyclarr-create" = tmpfilesLib.createFoldersUsingDefaultRule [
    storeRoot
  ];
}
