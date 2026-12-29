{
  writeShellApplication,
  apprise,
  coreutils,
  getopt,
  ripgrep,
  systemd,
}:
writeShellApplication {
  name = "systemd-onfailure-notify";
  runtimeInputs = [
    apprise
    coreutils
    getopt
    ripgrep
    systemd
  ];
  text = ''
    TEMP=$(getopt -o "" -l apprise-config:,unit:,lines: -- "$@") || exit 1
    eval set -- "$TEMP"

    APPRISE_CONFIG=""
    UNIT_NAME=""
    LINES_COUNT=500

    while [[ "$1" != "--" ]]; do
      case "$1" in
        --apprise-config) APPRISE_CONFIG="$2"; shift 2 ;;
        --unit) UNIT_NAME="$2"; shift 2 ;;
        --lines) LINES_COUNT="$2"; shift 2 ;;
        *) echo "Unknown option: $1" >&2; exit 1 ;;
      esac
    done
    shift # Skip the "--"

    [[ -z "$APPRISE_CONFIG" || -z "$UNIT_NAME" ]] && {
      echo "--apprise-config and --unit are required" >&2
      exit 1
    }

    umask 077
    LOGS_DIR=$(mktemp -d)
    trap 'rm -rf "$LOGS_DIR"' EXIT

    STATUS=$(systemctl status "''${UNIT_NAME}" --no-pager 2>&1 | rg --only-matching "Active:\s(?P<status>.+)" --replace '$status' || true)

    NOW=$(date +'%Y-%m-%dT%H-%M-%S')
    LOGS_FILENAME="''${LOGS_DIR}/''${UNIT_NAME}_''${NOW}.log"
    LOGS=$(journalctl --boot --no-pager --output short-iso --no-hostname --unit "''${UNIT_NAME}" --lines "''${LINES_COUNT}")

    echo "''${LOGS}" > "''${LOGS_FILENAME}"

    MESSAGE_BODY=$(cat <<EOF
    Service **''${UNIT_NAME}** failed!

    **Status**: ''${STATUS}
    EOF
    )

    apprise --config="''${APPRISE_CONFIG}" --input-format="markdown" --body="''${MESSAGE_BODY}" --attach="''${LOGS_FILENAME}"
  '';
}
