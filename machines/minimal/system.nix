{
  system.stateVersion = "26.11";

  # Installation uses `nixos-install --flake /config#...`, so the bundled NixOS channel is unnecessary.
  system.installer.channel.enable = false;
}
