{
  autheliaLib,
  config,
  pkgs,
  lib,
  ...
}:
let
  calendarSync = config.sops.placeholder."lldap/users/service_calendar_sync/username";
  user1 = config.sops.placeholder."lldap/users/user_1/username";

  # Column order and names of Radicale's CSV sharing database.
  # See https://github.com/Kozea/Radicale/blob/c23d6759c70bfa5554b2baeaa01df83ea51bafc7/SHARING.md
  fields = [
    "ShareType"
    "PathOrToken"
    "PathMapped"
    "Conversion"
    "Owner"
    "User"
    "Permissions"
    "EnabledByOwner"
    "EnabledByUser"
    "HiddenByOwner"
    "HiddenByUser"
    "TimestampCreated"
    "TimestampUpdated"
    "Properties"
    "Actions"
  ];

  mkShare =
    {
      uuid,
      name,
      owner,
      target ? ":${autheliaLib.groups.Users}",
    }:
    let
      isGroup = lib.hasPrefix ":" target;
      path = if isGroup then "/{user}/${name}/" else "/${target}/${name}/";
    in
    {
      ShareType = "map";
      PathOrToken = path;
      PathMapped = "/${owner}/${uuid}/";
      Conversion = "none";
      Owner = owner;
      User = target;
      Permissions = "r";
      EnabledByOwner = "true";
      EnabledByUser = "true";
      HiddenByOwner = "false";
      HiddenByUser = "false";
      TimestampCreated = "0";
      TimestampUpdated = "0";
      Properties = "";
      Actions = "";
    };

  rows = [
    (mkShare {
      owner = calendarSync;
      uuid = "9ee05758-e1a8-9d08-d9ca-b04c0a95f04b";
      name = "holidays-ukraine";
    })
    (mkShare {
      owner = calendarSync;
      uuid = "bcd253a2-bfe6-23fe-3166-64c7d654f5af";
      name = "holidays-japan";
    })
    (mkShare {
      owner = calendarSync;
      uuid = "39e0d76d-7053-c474-7310-e935082f2ec8";
      name = "oncall";
      target = user1;
    })
  ];

  ssvLine = values: lib.concatStringsSep ";" values;

  renderRow = row: ssvLine (map (field: row.${field}) fields);
in
{
  sops.templates."radicale/sharing.csv" = {
    file = pkgs.writeText "radicale-sharing.csv" (lib.concatLines ([ (ssvLine fields) ] ++ map renderRow rows));
    restartUnits = [
      config.systemd.services.radicale.name
    ];
  };
}
