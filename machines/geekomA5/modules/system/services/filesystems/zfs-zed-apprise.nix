{
  config,
  pkgs,
  ...
}:
let
  filename = "zfs-zed-apprise.yaml";
  zed-apprise = pkgs.callPackage ./_zed-apprise.nix {
    appriseConfigPath = config.sops.templates."zfs/${filename}".path;
  };
in
{
  sops.templates."zfs/${filename}".file = pkgs.writers.writeYAML filename {
    urls = [
      config.sops.placeholder."apprise/urls/telegram_fs_scrub"
    ];
  };

  environment.etc."zfs/zed.d/all-apprise.sh".source = zed-apprise;

  services.zfs.zed.settings = {
    ZED_NOTIFY_INTERVAL_SECS = 3600;
    ZED_NOTIFY_VERBOSE = 0;
  };
}
