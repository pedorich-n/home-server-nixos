{
  lib,
  ...
}:
{
  systemd = {
    enableStrictShellChecks = lib.mkDefault true;
  };
}
