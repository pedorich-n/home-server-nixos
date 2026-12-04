{
  storageLib,
  ...
}:
{
  systemd.tmpfiles.settings."90-ollama" = {
    "${storageLib.storePath "ollama"}" = {
      d = {
        mode = "0700";
      };
    };
  };
}
