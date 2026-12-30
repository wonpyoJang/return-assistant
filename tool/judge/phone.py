"""휴대폰으로 찍은 사진을 이 컴퓨터가 받아 Gemini에 물어본다.

개발용이다. 같은 와이파이에서만 쓰고, 다 쓰면 Ctrl+C로 끈다.
"""

import argparse
import io
import json
import secrets
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Lock

from PIL import Image

import issues
from check import check
from judge import Stopped, connect

PAGE = Path(__file__).with_name("phone.html")
TOKEN = Path(__file__).with_name(".token")
MAX_BYTES = 15_000_000


def make_handler(client, token: str, limit: int):
    lock = Lock()
    sent = 0

    class Handler(BaseHTTPRequestHandler):
        timeout = 30

        def do_GET(self):
            if self.path != f"/{token}/":
                return self.reply(404, {"error": "없는 주소"})
            html = issues.fill(PAGE.read_text()).encode()
            self.reply(200, html, "text/html; charset=utf-8")

        def do_POST(self):
            nonlocal sent
            if self.path != f"/{token}/judge":
                return self.reply(404, {"error": "없는 주소"})
            size = int(self.headers.get("Content-Length") or 0)
            if not 0 < size <= MAX_BYTES:
                return self.reply(413, {"error": "사진이 없거나 너무 큽니다"})
            photo = io.BytesIO(self.rfile.read(size))
            try:
                Image.open(photo).verify()
            except Exception:
                return self.reply(400, {"error": "사진을 읽지 못했습니다"})
            photo.seek(0)
            with lock:
                if sent >= limit:
                    return self.reply(429, {"error": "정한 장수를 다 썼습니다"})
                sent += 1
            try:
                answer, seconds, error = check(client, photo)
            except Stopped as reason:
                print(f"멈춤: {reason}", flush=True)
                return self.reply(502, {"error": "Gemini가 거절했습니다"})
            print(f"{sent}/{limit} {seconds:.1f}초 {error}", flush=True)
            self.reply(
                200,
                {
                    "check": answer and answer.model_dump(),
                    "seconds": round(seconds, 1),
                    "error": error,
                    "left": limit - sent,
                },
            )

        def reply(self, status, body, kind="application/json"):
            if isinstance(body, dict):
                body = json.dumps(body, ensure_ascii=False).encode()
            self.send_response(status)
            self.send_header("Content-Type", kind)
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.send_header("Referrer-Policy", "no-referrer")
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *args):
            """주소에 든 비밀 글자를 기록에 남기지 않는다."""

    return Handler


def saved_token() -> str:
    """앱을 다시 설치하지 않아도 되게 주소의 비밀 글자를 계속 쓴다."""
    if not TOKEN.exists():
        TOKEN.touch(mode=0o600)
        TOKEN.write_text(secrets.token_urlsafe(12))
    return TOKEN.read_text()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--host", required=True, help="이 컴퓨터의 와이파이 주소")
    parser.add_argument("--port", type=int, default=8792)
    parser.add_argument("--limit", type=int, default=40, help="보낼 최대 장수")
    args = parser.parse_args()
    token = saved_token()
    handler = make_handler(connect(), token, args.limit)
    server = ThreadingHTTPServer((args.host, args.port), handler)
    print(f"http://{args.host}:{args.port}/{token}/", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
