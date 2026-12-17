{
  config,
  storageLib,
  ...
}:
{
  systemd.tmpfiles.settings."90-zigbee2mqtt-create" = {
    "${storageLib.storePath "home-automation/zigbee2mqtt"}" = {
      "d" = {
        user = config.users.users.zigbee2mqtt.name;
        group = config.users.users.zigbee2mqtt.group;
        mode = "0700";
      };
    };
  };
}
