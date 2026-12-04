{
  storageLib,
  tmpfilesLib,
  ...
}:
{
  systemd.tmpfiles.settings."90-llama-cpp" = tmpfilesLib.createFoldersUsingDefaultRule [
    (storageLib.storePath "llama-cpp")
    (storageLib.storePath "llama-cpp/models")
  ];
}
