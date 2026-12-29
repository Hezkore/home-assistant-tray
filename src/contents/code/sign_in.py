"""Waits while a person logs in to Home Assistant in their browser, and prints the login as JSON.

sign_in.py PORT ADDRESS FINISHED_TEXT

http://127.0.0.1:PORT/SECRET/login-page gives the address of the page to open in the browser.
SECRET is in the environment, so no other user or web page of this computer can ask.
Follows https://developers.home-assistant.io/docs/auth_api with PKCE, as a native app that listens on this computer.
"""

import base64
import hashlib
import html
import json
import os
import secrets
import sys
import threading
import urllib.parse
import urllib.request
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

LOGIN_SECONDS = 600
ANSWER_SECONDS = 15


def challenge_for(verifier: str) -> str:
    return base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).rstrip(b"=").decode()


class LoginListener(ThreadingHTTPServer):
    """Waits on this computer for the browser to come back with the code of a login."""

    def __init__(self, home_address: str, port: int, finished_text: str) -> None:
        super().__init__(("127.0.0.1", port), LoginRequest)
        self.address = f"http://127.0.0.1:{port}"
        self.state = secrets.token_urlsafe(32)
        self.verifier = secrets.token_urlsafe(64)
        self.login_page = f"{home_address}/auth/authorize?" + urllib.parse.urlencode({
            "client_id": self.address,
            "redirect_uri": f"{self.address}/",
            "state": self.state,
            "code_challenge": challenge_for(self.verifier),
            "code_challenge_method": "S256",
        })
        self.finished_page = (
            f'<!DOCTYPE html><meta charset="utf-8"><meta name="color-scheme" content="light dark">'
            f"<title>{html.escape(finished_text)}</title>"
            f'<body style="font: 1.5em system-ui; display: grid; place-content: center; height: 90vh">'
            f"{html.escape(finished_text)}"
        )
        self.code: str | None = None
        self.finished = threading.Event()

    def wait_for_code(self) -> str | None:
        self.finished.wait(LOGIN_SECONDS)
        self.shutdown()
        return self.code


class LoginRequest(BaseHTTPRequestHandler):
    server: LoginListener
    timeout = 10

    def do_GET(self) -> None:
        if secrets.compare_digest(self.path.encode(), f"/{os.environ['SECRET']}/login-page".encode()):
            self.answer("text/plain", self.server.login_page)
            return

        query = dict(urllib.parse.parse_qsl(urllib.parse.urlsplit(self.path).query))
        is_our_login = secrets.compare_digest(query.get("state", "").encode(), self.server.state.encode())
        if not is_our_login or "code" not in query:
            self.send_error(HTTPStatus.NOT_FOUND)
            return

        self.answer("text/html", self.server.finished_page)
        self.server.code = query["code"]
        self.server.finished.set()

    def answer(self, content_type: str, text: str) -> None:
        content = text.encode()
        self.send_response(HTTPStatus.OK)
        self.send_header("Content-Type", f"{content_type}; charset=utf-8")
        self.send_header("Content-Length", str(len(content)))
        self.end_headers()
        self.wfile.write(content)

    def log_message(self, format: str, *args: object) -> None:
        """Print nothing, since the request holds the code of the login."""


def exchange_code(home_address: str, listener: LoginListener, code: str) -> str:
    form = urllib.parse.urlencode({
        "grant_type": "authorization_code",
        "code": code,
        "client_id": listener.address,
        "code_verifier": listener.verifier,
    })
    with urllib.request.urlopen(f"{home_address}/auth/token", form.encode(), timeout=ANSWER_SECONDS) as answer:
        return json.load(answer)["refresh_token"]


def main() -> None:
    port, home_address, finished_text = sys.argv[1:]

    with LoginListener(home_address, int(port), finished_text) as listener:
        threading.Thread(target=listener.serve_forever, daemon=True).start()
        code = listener.wait_for_code()
        if code is None:
            sys.exit("nobody logged in")
        print(json.dumps({"client": listener.address, "token": exchange_code(home_address, listener, code)}))


if __name__ == "__main__":
    main()
