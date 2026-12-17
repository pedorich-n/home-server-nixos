{
  storageLib,
  tmpfilesLib,
  ...
}:
let
  storeRoot = storageLib.storePath "n8n";
in
{
  systemd.tmpfiles.settings."90-n8n-create" = tmpfilesLib.createFoldersUsingDefaultRule [
    storeRoot
    "${storeRoot}/home"
  ];
}
