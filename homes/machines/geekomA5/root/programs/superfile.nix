{
  config,
  lib,
  pkgs,
  ...
}:
{
  programs.superfile = {
    enable = true;
    package = pkgs.superfile;
  };

  home.shellAliases = lib.mkIf config.programs.superfile.enable {
    spf = "superfile";
  };
}
