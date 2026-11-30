{
  config,
  ...
}:
{
  boot.initrd = {
    availableKernelModules = [
      "r8169" # Ethernet. Detected with `lspci -v`
    ];

    # Must exist before PID 1 (systemd) arms `RuntimeWatchdogSec`, which happens before `boot.kernelModules` load.
    kernelModules = [
      "sp5100_tco" # AMD hardware watchdog
    ];

    network.ssh.hostKeys = [
      "/etc/initrd/ssh/ssh_host_rsa_key"
      "/etc/initrd/ssh/ssh_host_ed25519_key"
    ];
    systemd = {
      enable = true;

      network.networks."10-uplink" = config.systemd.network.networks."10-uplink";
    };
  };

  custom.boot.initrd.network.tailscale = {
    enable = true;

    authKeyFile = config.sops.secrets."tailscale/oauth_clients/initrd/secret".path;
    authKeyParameters = {
      ephemeral = true;
    };

    extraUpFlags = [
      "--ssh"
      "--advertise-tags=tag:ssh,tag:initramfs"
    ];
  };
}
