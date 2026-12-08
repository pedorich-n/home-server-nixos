{
  inputs,
  lib,
  ...
}:
let
  inputsToUse = {
    inherit (inputs) nixpkgs nixpkgs-unstable;
  };
in
{
  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [ "@wheel" ];
      auto-optimise-store = lib.mkDefault true;
    };

    gc = {
      automatic = lib.mkDefault true;
      dates = lib.mkDefault "Fri *-*-* 04:00:00"; # Weekly at 04:00
      options = lib.mkDefault "--delete-older-than 30d";
    };

    optimise = {
      automatic = lib.mkDefault true;
      dates = lib.mkDefault [ "Fri *-*-* 05:00:00" ]; # Weekly at 05:00
    };

    channel.enable = false; # remove nix-channel related tools & configs, use flakes instead.

    registry = lib.mapAttrs (_: input: { flake = input; }) inputsToUse;
  };
}
