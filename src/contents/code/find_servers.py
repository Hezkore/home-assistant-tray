"""Finds Home Assistant servers and prints them as JSON.

find_servers.py           looks at every address of the local network
find_servers.py ADDRESS   finds the server that a person means by ADDRESS
"""

import http.client
import ipaddress
import json
import socket
import ssl
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from collections.abc import Iterator
from threading import Thread

HOME_ASSISTANT_PORT = 8123
DEFAULT_PORTS = {"https": 443, "http": 80}
LOCAL_CONNECT_SECONDS = 1
ANSWER_SECONDS = 5
LARGEST_ANSWER_BYTES = 65536


class UntrustedCertificate(Exception):
    pass


def origin_of(url: str) -> str:
    parts = urllib.parse.urlsplit(url)
    return f"{parts.scheme}://{parts.netloc}"


def find_home_assistant(address: str) -> str | None:
    """Return the address that Home Assistant answers on, which differs from the given one after a redirect."""
    try:
        with urllib.request.urlopen(f"{address}/auth/providers", timeout=ANSWER_SECONDS) as answer:
            is_home_assistant = "providers" in json.loads(answer.read(LARGEST_ANSWER_BYTES))
            return origin_of(answer.url) if is_home_assistant else None
    except urllib.error.URLError as error:
        if isinstance(error.reason, ssl.SSLCertVerificationError):
            raise UntrustedCertificate from error
        return None
    except (OSError, ValueError, TypeError, RecursionError, http.client.HTTPException):
        return None


class Search(Thread):
    """Looks at one address. A daemon thread, so the script ends without waiting for slower addresses."""

    def __init__(self, address: str, connect_seconds: float) -> None:
        super().__init__(daemon=True)
        self.address = address
        self.connect_seconds = connect_seconds
        self.found: str | None = None
        self.has_untrusted_certificate = False

    def run(self) -> None:
        parts = urllib.parse.urlsplit(self.address)
        try:
            socket.create_connection((parts.hostname, parts.port or DEFAULT_PORTS[parts.scheme]), self.connect_seconds).close()
            self.found = find_home_assistant(self.address)
        except UntrustedCertificate:
            self.has_untrusted_certificate = True
        except (OSError, ValueError):
            return


def search(addresses: list[str], connect_seconds: float) -> Iterator[Search]:
    """Look at all addresses at once, and give each search in order when it ended or ran out of time."""
    searches = [Search(address, connect_seconds) for address in addresses]
    for one in searches:
        one.start()
    deadline = time.monotonic() + ANSWER_SECONDS
    for one in searches:
        one.join(max(0, deadline - time.monotonic()))
        yield one


def possible_addresses(typed: str) -> list[str]:
    typed = typed.strip()
    try:
        parts = urllib.parse.urlsplit(typed if "://" in typed else f"//{typed}")
        has_port = parts.port is not None
    except ValueError:
        return []

    if not parts.hostname:
        return []
    if parts.scheme:
        return [origin_of(typed)] if parts.scheme in DEFAULT_PORTS else []
    home_assistant = [] if has_port else [f"http://{parts.netloc}:{HOME_ASSISTANT_PORT}"]
    return [f"https://{parts.netloc}", *home_assistant, f"http://{parts.netloc}"]


def local_addresses() -> list[str]:
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
        try:
            # Connecting a datagram socket sends nothing. It only picks the network that leads to the internet.
            probe.connect(("192.0.2.1", 9))
        except OSError:
            return []
        own_address = ipaddress.ip_address(probe.getsockname()[0])

    if not own_address.is_private:
        return []
    return [f"http://{host}:{HOME_ASSISTANT_PORT}" for host in ipaddress.ip_network(f"{own_address}/24", strict=False).hosts()]


def main() -> None:
    if len(sys.argv) == 1:
        print(json.dumps({"addresses": [one.found for one in search(local_addresses(), LOCAL_CONNECT_SECONDS) if one.found]}))
        return

    has_untrusted_certificate = False
    for one in search(possible_addresses(sys.argv[1]), ANSWER_SECONDS):
        if one.found:
            print(json.dumps({"addresses": [one.found]}))
            return
        has_untrusted_certificate |= one.has_untrusted_certificate
    print(json.dumps({"addresses": [], "hasUntrustedCertificate": has_untrusted_certificate}))


if __name__ == "__main__":
    main()
