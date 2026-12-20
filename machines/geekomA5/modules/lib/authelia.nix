{
  networkingLib,
  ...
}:
{
  _module.args.autheliaLib = {
    issuerUrl = networkingLib.mkLocalUrl "authelia";
    discoveryUrl = "${networkingLib.mkLocalUrl "authelia"}/.well-known/openid-configuration";

    # Should be the same as
    #LINK - machines/geekomA5/modules/system/services/lldap/bootstrap/_groups.nix
    groups = {
      Admins = "Admins";
      Users = "Users";
      Service = "Service";
    };

    # Authelia subjects are OR-of-ANDs: outer list entries are alternatives, and an inner list requires matching all groups in it.
    mkSubject = groups: map (group: map (g: "group:${g}") (if builtins.isList group then group else [ group ])) groups;
  };
}
