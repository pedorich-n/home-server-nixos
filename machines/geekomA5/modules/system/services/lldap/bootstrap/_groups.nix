{
  autheliaLib,
  runCommand,
  lib,
}:
let
  groups = lib.attrValues autheliaLib.groups;
in
runCommand "generate-ldap-groups" { } ''
  mkdir -p $out

  ${lib.concatLines (map (group: "echo '${builtins.toJSON { name = group; }}' > $out/${group}.json") groups)}
''
