{
  lib,
  ...
}:
{
  programs.zsh = {
    enable = lib.mkDefault true;
  };
}
