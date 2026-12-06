{
  inputs,
  lib,
  ...
}:
{
  imports = [
    inputs.home-manager-config.homePresetModules.common
  ];

  home = {
    enableNixpkgsReleaseCheck = lib.mkDefault false; # Don't compare nixpkgs and HM versions
    shell = {
      enableNushellIntegration = lib.mkDefault false;
    };
  };

}
