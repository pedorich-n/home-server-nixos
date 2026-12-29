{
  curl,
  jo,
  jq,
  lldap,
  makeWrapper,
  stdenvNoCC,
  lib,
}:
stdenvNoCC.mkDerivation {
  pname = "lldap-bootstrap";
  inherit (lldap) version src;

  nativeBuildInputs = [ makeWrapper ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    mkdir -p $out/bin
    cp $src/scripts/bootstrap.sh $out/bin/lldap-bootstrap

    wrapProgram $out/bin/lldap-bootstrap \
      --set LLDAP_SET_PASSWORD_PATH ${lib.getExe' lldap "lldap_set_password"} \
      --prefix PATH : ${
        lib.makeBinPath [
          curl
          jo
          jq
        ]
      }

  '';

  meta = {
    description = "Bootstrap script for LLDAP";
    inherit (lldap.meta) license;
    mainProgram = "lldap-bootstrap";
  };
}
