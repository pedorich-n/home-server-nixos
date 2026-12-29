{
  networkingLib,
  ...
}:
{
  _module.args.autheliaLib = rec {
    issuerUrl = networkingLib.mkLocalUrl "authelia";
    discoveryUrl = "${networkingLib.mkLocalUrl "authelia"}/.well-known/openid-configuration";
    socketPath = "/run/authelia-main/authelia.sock";

    # Should be the same as
    #LINK - machines/geekomA5/modules/system/services/lldap/bootstrap/_groups.nix
    groups = {
      Admins = "Admins";
      Users = "Users";
      Service = "Service";
    };

    # Named authorization tiers, expressed in mkSubject's OR-of-ANDs format.
    policies = {
      admins = [
        groups.Admins
      ];
      users = [
        groups.Admins
        groups.Users
      ];
      service = [
        groups.Admins
        groups.Users
        groups.Service
      ];
    };

    # Authelia subjects are OR-of-ANDs: outer list entries are alternatives, and an inner list requires matching all groups in it.
    mkSubject = groups: map (group: map (g: "group:${g}") (if builtins.isList group then group else [ group ])) groups;
  };
}
