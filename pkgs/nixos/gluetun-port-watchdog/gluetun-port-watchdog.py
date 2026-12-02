import json
import logging
import os
import socket
import sys
import time
from dataclasses import asdict, dataclass
from pathlib import Path

import requests

TIMEOUT = 5
THRESHOLD = 3
RECOVERY_COOLDOWN = 3600

LOGGER = logging.getLogger("gluetun-port-watchdog")


logging.basicConfig(level=logging.INFO, format="%(message)s", stream=sys.stdout, force=True)


def _as_int(value: object) -> int:
    try:
        return max(int(value), 0)
    except (TypeError, ValueError):
        return 0


@dataclass
class State:
    fail_count: int = 0
    last_recovery: int = 0

    @classmethod
    def load(cls, path: Path) -> "State":
        try:
            data = json.loads(path.read_text())
        except (OSError, ValueError):
            return cls()

        if not isinstance(data, dict):
            return cls()

        return cls(
            fail_count=_as_int(data.get("fail_count")),
            last_recovery=_as_int(data.get("last_recovery")),
        )

    def save(self, path: Path) -> None:
        path.write_text(f"{json.dumps(asdict(self))}\n")


def tcp_connectable(host: str, port: int, timeout: float = TIMEOUT) -> tuple[bool, str]:
    try:
        with socket.create_connection((host, port), timeout=timeout):
            return True, ""
    except OSError as exc:
        return False, str(exc)


def internet_up() -> bool:
    return any(tcp_connectable(host, 443, timeout=3)[0] for host in ("1.1.1.1", "8.8.8.8"))


def gluetun_healthy(session: requests.Session, port: int) -> bool:
    try:
        response = session.get(f"http://127.0.0.1:{port}/", timeout=TIMEOUT)
    except requests.RequestException:
        return False
    return response.status_code == 200


def vpn_running(session: requests.Session, base_url: str) -> bool:
    try:
        response = session.get(f"{base_url}/v1/vpn/status", timeout=TIMEOUT)
        response.raise_for_status()
        return response.json().get("status") == "running"
    except (requests.RequestException, ValueError):
        return False


def exit_ip(session: requests.Session, base_url: str) -> str | None:
    try:
        response = session.get(f"{base_url}/v1/publicip/ip", timeout=TIMEOUT)
        response.raise_for_status()
        address = response.json().get("public_ip")
    except (requests.RequestException, ValueError):
        return None
    return address if isinstance(address, str) and address else None


def main() -> int:

    port = int(os.environ["VPN_FORWARDED_PORT"])
    health_port = int(os.environ["GLUETUN_HEALTH_PORT"])
    control_port = int(os.environ["GLUETUN_CONTROL_PORT"])

    state_dir = Path(os.environ.get("STATE_DIRECTORY", "/var/lib/gluetun-port-watchdog"))
    state_dir.mkdir(parents=True, exist_ok=True)
    state_file = state_dir / "state.json"
    state = State.load(state_file)

    control_url = f"http://127.0.0.1:{control_port}"

    session = requests.Session()
    session.trust_env = False

    if not internet_up():
        LOGGER.warning("host internet is down; skipping port check")
        return 0

    if not gluetun_healthy(session, health_port):
        LOGGER.warning("gluetun health endpoint is not OK; leaving recovery to gluetun")
        return 0

    if not vpn_running(session, control_url):
        LOGGER.warning("gluetun VPN is not running; skipping port check")
        return 0

    address = exit_ip(session, control_url)
    if address is None:
        LOGGER.warning("cannot read gluetun exit IP; skipping port check")
        return 0

    reachable, error = tcp_connectable(address, port)
    if reachable:
        state.fail_count = 0
        state.save(state_file)
        LOGGER.info(f"forwarded port {port} is reachable through {address}")
        return 0

    state.fail_count += 1
    state.save(state_file)
    LOGGER.warning(f"forwarded port {port} is unreachable through {address} (consecutive failures: {state.fail_count}): {error}")

    if state.fail_count < THRESHOLD:
        return 0

    now = int(time.time())
    if state.last_recovery > 0 and now - state.last_recovery < RECOVERY_COOLDOWN:
        elapsed = (now - state.last_recovery) // 60
        LOGGER.info(f"a recovery was requested {elapsed} min ago; skipping")
        return 0

    state.last_recovery = now
    state.save(state_file)
    LOGGER.warning("forwarded port is still unreachable; requesting a gluetun restart")
    return 1


if __name__ == "__main__":
    sys.exit(main())
