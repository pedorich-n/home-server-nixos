{
  config,
  storageLib,
  ...
}:
{
  systemd.tmpfiles.settings."90-mosquitto-create" = {
    "${storageLib.storePath "home-automation/mosquitto"}" = {
      "d" = {
        user = config.users.users.mosquitto.name;
        group = config.users.users.mosquitto.group;
        mode = "0700";
      };
    };
  };
}
