"""Records the microphone of the desktop, and gives the sound piece by piece as raw 16-bit mono.

listen.py PORT RATE

http://127.0.0.1:PORT/SECRET/ waits for the next piece and answers with it. Ends when nobody asks anymore.
SECRET is in the environment, so no other user or web page of this computer can listen.
"""

import os
import secrets
import shutil
import subprocess
import sys
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, HTTPServer

IDLE_SECONDS = 5
LARGEST_PIECE = 32000


def recorder_command(rate: str) -> list[str]:
    commands = [
        ["parecord", "--raw", "--format=s16le", "--channels=1", f"--rate={rate}", "--latency-msec=50", "--client-name=Home Assistant Tray"],
        ["pw-record", "--raw", "--format=s16", "--channels=1", f"--rate={rate}", "--latency=50ms", "-"],
    ]
    for command in commands:
        if shutil.which(command[0]):
            return command
    sys.exit("neither parecord nor pw-record is here")


class SoundServer(HTTPServer):
    timeout = IDLE_SECONDS

    def __init__(self, port: int, recorder: subprocess.Popen) -> None:
        super().__init__(("127.0.0.1", port), SoundRequest)
        self.recorder = recorder
        self.is_needed = True

    def handle_timeout(self) -> None:
        self.is_needed = False


class SoundRequest(BaseHTTPRequestHandler):
    server: SoundServer
    timeout = IDLE_SECONDS

    def do_GET(self) -> None:
        if not secrets.compare_digest(self.path.encode(), f"/{os.environ['SECRET']}/".encode()):
            self.send_error(HTTPStatus.NOT_FOUND)
            return

        piece = self.server.recorder.stdout.read1(LARGEST_PIECE)
        if not piece:
            self.server.is_needed = False
            self.send_error(HTTPStatus.GONE)
            return
        self.send_response(HTTPStatus.OK)
        self.send_header("Content-Type", "application/octet-stream")
        self.send_header("Content-Length", str(len(piece)))
        self.end_headers()
        self.wfile.write(piece)

    def log_message(self, format: str, *args: object) -> None:
        """Print nothing for each of the many pieces."""


def main() -> None:
    port, rate = sys.argv[1:]

    with (
        subprocess.Popen(recorder_command(rate), stdout=subprocess.PIPE) as recorder,
        SoundServer(int(port), recorder) as server,
    ):
        while server.is_needed:
            server.handle_request()
        recorder.terminate()
    sys.exit("the recording ended")


if __name__ == "__main__":
    main()
