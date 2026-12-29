{
  lib,
  ...
}:
{
  i18n = {
    defaultLocale = lib.mkDefault "en_US.UTF-8";
    extraLocaleSettings = {
      "LC_TIME" = lib.mkDefault "en_GB.UTF-8"; # dd/MM/YYYY
      "LC_MEASUREMENT" = lib.mkDefault "en_GB.UTF-8"; # Metric
      "LC_PAPER" = lib.mkDefault "en_GB.UTF-8"; # A4
      "LC_NUMERIC" = lib.mkDefault "C"; # Dot, no digit grouping
    };

    supportedLocales = lib.mkDefault [
      "en_US.UTF-8/UTF-8"
      "en_GB.UTF-8/UTF-8"
    ];
  };

  time.timeZone = lib.mkDefault "Asia/Tokyo";
}
