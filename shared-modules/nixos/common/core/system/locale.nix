{
  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
      "LC_TIME" = "en_GB.UTF-8"; # dd/MM/YYYY
      "LC_MEASUREMENT" = "en_GB.UTF-8"; # Metric
      "LC_PAPER" = "en_GB.UTF-8"; # A4
      "LC_NUMERIC" = "C"; # Dot, no digit grouping
    };

    supportedLocales = [
      "en_US.UTF-8/UTF-8"
      "en_GB.UTF-8/UTF-8"
    ];
  };

  time.timeZone = "Asia/Tokyo";
}
