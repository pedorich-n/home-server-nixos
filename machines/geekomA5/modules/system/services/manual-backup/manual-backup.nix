{
  config,
  lib,
  storageLib,
  ...
}:
{
  options.custom.manual-backup = {
    root = lib.mkOption {
      type = lib.types.str;
      default = storageLib.storePath "manual-backup";
      readOnly = true;
    };

    owner = {
      user = lib.mkOption {
        type = lib.types.str;
        default = config.users.users.user.name;
        readOnly = true;
      };

      group = lib.mkOption {
        type = lib.types.str;
        default = config.users.groups.media.name;
        readOnly = true;
      };
    };
  };
}
