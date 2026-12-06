{
  config,
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "mail";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    "archive"
    "trash"
  ];

  foldersToSetPermissions = [
    storeRoot
  ];

  rule = {
    user = config.users.users.mbsync.name;
    group = config.users.groups.mail.name;
    mode = "0770";
  };
in
{
  systemd.tmpfiles.settings = {
    "90-mail-create" = tmpfilesLib.applyRuleToFolders { "d" = rule; } foldersToCreate;
    "91-mail-set" = tmpfilesLib.applyRuleToFolders { "Z" = rule; } foldersToSetPermissions;
  };
}
