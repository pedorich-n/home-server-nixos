{
  config,
  lib,
  ...
}:
{
  config = lib.mkIf config.boot.loader.systemd-boot.enable {
    boot.loader.systemd-boot.bootCounting = {
      enable = lib.mkDefault true;
      tries = lib.mkDefault 3;
    };
  };
}
