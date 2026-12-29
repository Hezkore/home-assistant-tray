"""Prints which device answers at an address, as JSON.

find_device.py ADDRESS

Any device can answer at a plain http address on another network. Its hardware address tells it from the home.
A router or a VPN leads to many devices, so the home's own address there is a part of the answer.
"""

import json
import socket
import subprocess
import sys
import urllib.parse

ANSWER_SECONDS = 5
HTTP_PORT = 80
THIS_COMPUTER = "this computer"


def ask_ip(*arguments: str) -> list[dict]:
    answer = subprocess.run(["ip", "-json", *arguments], capture_output=True, text=True, timeout=ANSWER_SECONDS, check=True)
    return json.loads(answer.stdout or "[]")


def has_hardware_addresses(interface: str) -> bool:
    return "NOARP" not in ask_ip("link", "show", "dev", interface)[0]["flags"]


def find_device(address: str) -> str:
    """Return a name that only this device has, and nothing when none answers."""
    parts = urllib.parse.urlsplit(address)
    try:
        with socket.create_connection((parts.hostname, parts.port or HTTP_PORT), ANSWER_SECONDS) as connection:
            host = connection.getpeername()[0]
    except OSError:
        return ""

    route = ask_ip("route", "get", host)[0]
    if route.get("type") == "local":
        return THIS_COMPUTER
    router = route.get("gateway")
    for neighbour in ask_ip("neigh", "show", "to", router or host, "dev", route["dev"]):
        if "lladdr" in neighbour:
            return f"{neighbour['lladdr']} {host}" if router else neighbour["lladdr"]
    return "" if has_hardware_addresses(route["dev"]) else f"{route['dev']} {route['prefsrc']} {host}"


if __name__ == "__main__":
    print(json.dumps({"device": find_device(sys.argv[1])}))
