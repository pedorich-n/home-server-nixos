{
  writers,
}:
writers.writePython3Bin "gluetun-port-watchdog" {
  libraries =
    ps:
    (with ps; [
      requests
    ]);
  flakeIgnore = [ "E501" ];
} (builtins.readFile ./gluetun-port-watchdog.py)
