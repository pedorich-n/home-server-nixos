{
  lib,
  runtimeShell,
  writeTextFile,
  shellcheck,
  stdenv,
  apprise,
  appriseConfigPath,
}:
writeTextFile {
  name = "zed-all-apprise.sh";
  executable = true;

  text = ''
    #!${runtimeShell}
    set -o nounset
    set -o pipefail

    if [ -f "$ZED_ZEDLET_DIR/zed.rc" ]; then
      . "$ZED_ZEDLET_DIR/zed.rc"
    fi
    . "$ZED_ZEDLET_DIR/zed-functions.sh"

    subclass=$ZEVENT_SUBCLASS
    case "$subclass" in
      scrub_finish | checksum | io_failure) ;;
      statechange)
        case "''${ZEVENT_VDEV_STATE_STR:-}" in
          DEGRADED | FAULTED | REMOVED | UNAVAIL) ;;
          *) exit 0 ;;
        esac
        ;;
      *) exit 0 ;;
    esac

    pool=$ZEVENT_POOL

    if [ "$subclass" = scrub_finish ] && [ "$ZED_NOTIFY_VERBOSE" -eq 0 ]; then
      status_x="$("$ZPOOL" status -x "$pool" 2>&1 || true)"
      case "$status_x" in
        *"'$pool' is healthy"*) exit 0 ;;
      esac
    fi

    zed_rate_limit "apprise;$pool;''${ZEVENT_VDEV_GUID:-0};$subclass" "$ZED_NOTIFY_INTERVAL_SECS" || exit 3

    status="$("$ZPOOL" status -v "$pool" 2>&1 || true)"

    body="$(
      cat <<EOF
    **ZFS \`$subclass\` event**

    - **Pool**: \`$pool\` (''${ZEVENT_POOL_GUID:-n/a})
    - **Vdev**: \`''${ZEVENT_VDEV_PATH:-n/a}\` (''${ZEVENT_VDEV_STATE_STR:-n/a})
    - **Error**: ''${ZEVENT_ZIO_ERR:-n/a}
    - **Time**: $ZEVENT_TIME_STRING

    \`\`\`
    $status
    \`\`\`
    EOF
    )"

    exec ${lib.getExe apprise} --config=${appriseConfigPath} \
      --storage-mode=memory \
      --title="ZFS $subclass on $pool" \
      --input-format=markdown \
      --body="$body"
  '';

  checkPhase = ''
    ${stdenv.shellDryRun} "$target"
    ${lib.getExe shellcheck} --exclude=SC1091 "$target"
  '';
}
