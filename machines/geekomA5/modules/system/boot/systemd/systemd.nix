{
  systemd.settings.Manager = {
    # NOTE DefaultTimeoutStopSec is caused by `libpod-<id>.scope` and `libpod-conmon-<id>.scope` units delaying the shutdown.
    # It's not clear what exactly causes it, see https://github.com/containers/podman/issues/19815
    # Because non-service systemd units don't have their own timeout I am forced to set this default value
    # See https://github.com/systemd/systemd/issues/13871#issuecomment-547820111 & https://github.com/systemd/systemd/issues/8395
    DefaultTimeoutStopSec = 30;

    # NOTE DefaultTimeoutStartSec is here to make sure no service halts the boot process by taking forever to start
    DefaultTimeoutStartSec = 120;

    # NOTE Reboots the machine if the kernel wedges or panics. Requires /dev/watchdog0 to exist before PID 1 arms it.
    RuntimeWatchdogSec = "90s";

    # NOTE Hardware watchdog for the reboot/shutdown in case anything stalls the process (like a failed umount).
    RebootWatchdogSec = "5min";
  };
}
