{
  storageLib,
  ...
}:
{
  systemd.tmpfiles.settings."90-ollama" = {
    "${storageLib.storePath "ollama"}" = {
      d = {
        user = "-";
        group = "-";
        mode = "0700";
      };
    };
  };
}
