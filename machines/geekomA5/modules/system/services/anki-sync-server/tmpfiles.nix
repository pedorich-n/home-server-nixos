{
  storageLib,
  ...
}:
{
  systemd.tmpfiles.settings."90-anki-sync-server" = {
    "${storageLib.storePath "anki-sync-server"}" = {
      "d" = {
        mode = "0750";
      };
    };
  };
}
