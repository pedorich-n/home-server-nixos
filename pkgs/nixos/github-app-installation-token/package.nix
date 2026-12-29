{
  writeShellApplication,
  coreutils,
  curl,
  jq,
  openssl,
  ...
}:
writeShellApplication {
  name = "github-app-installation-token";
  runtimeInputs = [
    coreutils
    curl
    jq
    openssl
  ];

  text = builtins.readFile ./app_token.sh;
}
