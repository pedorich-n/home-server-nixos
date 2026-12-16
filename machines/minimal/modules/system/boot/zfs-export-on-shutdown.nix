{
  config,
  lib,
  pkgs,
  ...
}:
let
  zpoolCmd = lib.getExe' config.boot.zfs.package "zpool";
in
{
  # Backport of https://github.com/NixOS/nixpkgs/pull/590221
  systemd.shutdownRamfs.contents."/etc/systemd/system-shutdown/zpool".source = lib.mkForce (
    pkgs.writeShellScript "zpool-sync-shutdown" ''
      ${zpoolCmd} sync
      ${zpoolCmd} export -a
    ''
  );
}
