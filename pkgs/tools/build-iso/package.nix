{
  flake,
  writeShellApplication,
}:
writeShellApplication {
  name = "build-iso";
  meta.description = "Build NixOS ISO image from a given configuration";
  text = ''
    if [ "$#" -lt 1 ]; then
      echo "Usage: build-iso <nixos-config> [nix build args...]" >&2
      exit 1
    fi

    nixos_config=$1
    shift 1

    nix build "${flake}#nixosConfigurations.''${nixos_config}.config.system.build.isoImage" "$@"
  '';
}
