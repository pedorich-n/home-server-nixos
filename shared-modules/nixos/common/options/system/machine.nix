{
  lib,
  ...
}:
{
  options.custom.machineName = lib.mkOption {
    type = lib.types.str;
    readOnly = true;
    internal = true;
    description = "Name of the flake's nixosConfiguration for this machine.";
  };
}
