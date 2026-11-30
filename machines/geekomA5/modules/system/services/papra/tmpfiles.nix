{
  config,
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "papra";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    "data"
    "backup"
  ];

  foldersToSetPermissions = [
    storeRoot
  ];

  rule = {
    user = config.services.papra.user;
    group = config.services.papra.group;
    mode = "0750";
  };
in
{
  systemd.tmpfiles.settings = {
    "90-papra-create" = tmpfilesLib.applyRuleToFolders { "d" = rule; } foldersToCreate;
    "91-papra-set" = tmpfilesLib.applyRuleToFolders { "Z" = rule; } foldersToSetPermissions;
  };
}
