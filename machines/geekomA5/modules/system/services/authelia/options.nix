{
  lib,
  autheliaLib,
  ...
}:
{
  options.custom.services.authelia = {
    extraRules = lib.mkOption {
      type = lib.types.listOf (
        lib.types.submodule {
          options = {
            domain = lib.mkOption {
              type = lib.types.nonEmptyStr;
              description = "Protected domain for a forward-auth integration not declared through custom.services.caddy.hosts.";
            };
            policy = lib.mkOption {
              type = lib.types.enum (lib.attrNames autheliaLib.policies);
              description = "Authelia authorization tier.";
            };
          };
        }
      );
      default = [ ];
      description = "Additional Authelia access-control rules for forward-auth usage that cannot be expressed through a Caddy host declaration.";
    };
  };
}
