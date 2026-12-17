{
  inputs,
  config,
  pkgs-unstable,
  ...
}:
{
  imports = [ "${inputs.nixpkgs-unstable}/nixos/modules/services/networking/playit.nix" ];

  services.playit = {
    enable = true;
    package = pkgs-unstable.playit;
    secretPath = config.sops.secrets."playit/secret".path;
  };
}
