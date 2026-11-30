{
  config,
  lib,
  networkingLib,
  systemdLib,
  storageLib,
  ...
}:
{
  systemd.services.book-sync.unitConfig = lib.mkMerge [
    (systemdLib.requiresAfter [
      "grist.service"
    ])
    (systemdLib.writableMountConditions [ storageLib.store ])
  ];

  services.book-sync = {
    enable = true;
    environment = {
      ABS_BASE_URL = networkingLib.mkLocalUrl "audiobookshelf";

      GRIST_BASE_URL = networkingLib.mkLocalUrl "grist";
      GRIST_DOC_ID = "9yk1ZQFq5UwDfxeyL1o3eX";

      LOGGING_LEVEL = "DEBUG";
    };
    environmentFiles = [ config.sops.secrets."book-sync/main.env".path ];

    timerConfig = {
      OnCalendar = "*-*-* *:00:00"; # Every hour
      Persistent = true;
    };
  };
}
