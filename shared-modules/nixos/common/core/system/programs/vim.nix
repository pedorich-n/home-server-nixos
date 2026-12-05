{
  lib,
  pkgs,
  ...
}:
{
  programs.vim = {
    enable = lib.mkDefault true;
    package = lib.mkDefault pkgs.vim;
  };
}
