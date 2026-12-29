{
  autheliaLib,
  networkingLib,
  tmpfilesLib,
  pkgs,
  storageLib,
  ...
}:
let
  renderedTemplates = pkgs.callPackage ./_render-templates.nix {
    inherit autheliaLib networkingLib;
  };

  mergedHaSource = pkgs.runCommand "merged-ha-source" { } ''
    mkdir -p $out
    cp -rL --no-preserve=mode ${renderedTemplates}/. $out/
    cp -rL --no-preserve=mode ${./static}/. $out/
  '';

  storeRoot = storageLib.storePath "home-automation";
in
{
  systemd.tmpfiles.settings = {
    "90-homeassistant" = {
      "${storeRoot}/homeassistant" = {
        "C+" = tmpfilesLib.defaultDirRule // {
          argument = "${mergedHaSource}";
        };
      };
      "${storeRoot}/homeassistant/local" = {
        "d" = tmpfilesLib.defaultDirRule;
      };
    };
  };
}
