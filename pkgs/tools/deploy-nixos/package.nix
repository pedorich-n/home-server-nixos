{
  flake,
  writeShellApplication,
  deploy-rs,
}:
writeShellApplication {
  name = "deploy-nixos";
  meta.description = "Deploy given NixOS configuration to remote machines using deploy-rs";
  runtimeInputs = [
    deploy-rs
  ];
  text = ''
    if [ "$#" -lt 1 ]; then
      echo "Usage: deploy-nixos <nixos-config> [deploy args...]" >&2
      exit 1
    fi

    nixos_config=$1
    shift 1

    deploy "${flake}#''${nixos_config}" "$@"
  '';
}
