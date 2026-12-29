{
  config,
  lib,
  ...
}:
{
  _module.args.tmpfilesLib = rec {
    defaultDirRule = {
      user = config.users.users.user.name;
      group = config.users.users.user.group;
      mode = "0755";
    };

    defaultMediaDirRule = {
      user = config.users.users.user.name;
      group = config.users.groups.media.name;
      mode = "0775";
    };

    applyRuleToFolders = rule: folders: lib.genAttrs folders (_: rule);

    #LINK - See https://www.freedesktop.org/software/systemd/man/tmpfiles.d.html

    createFoldersUsingDefaultRule = folders: applyRuleToFolders { "d" = defaultDirRule; } folders;
    createFoldersUsingDefaultMediaRule = folders: applyRuleToFolders { "d" = defaultMediaDirRule; } folders;
  };
}
