"""서버 함수들이 함께 쓰는 요청 확인과 응답."""

import json
import os
import secrets
from http.server import BaseHTTPRequestHandler


class JsonHandler(BaseHTTPRequestHandler):
    def allowed(self, secret_name: str) -> bool:
        """비밀 값을 설정하지 않았으면 아무도 들이지 않는다."""
        secret = os.environ.get(secret_name)
        sent = self.headers.get("Authorization", "")
        if secret and secrets.compare_digest(
            sent.encode(), f"Bearer {secret}".encode()
        ):
            return True
        self.reply(401, {"error": "허락되지 않은 요청"})
        return False

    def body(self, limit: int) -> bytes | None:
        size = self.headers.get("Content-Length", "")
        if not size.isdecimal() or not 0 < int(size) <= limit:
            self.reply(413, {"error": "내용이 없거나 너무 큽니다"})
            return None
        return self.rfile.read(int(size))

    def json_body(self, limit: int = 1_000) -> dict | None:
        """보낸 JSON. 크기가 틀리면 None, 읽을 수 없으면 빈 값이다."""
        data = self.body(limit)
        if data is None:
            return None
        try:
            value = json.loads(data)
        except ValueError:
            return {}
        return value if isinstance(value, dict) else {}

    def reply(self, status: int, value: dict | list, **headers: str) -> None:
        data = json.dumps(value, ensure_ascii=False).encode()
        self.send(status, data, "application/json", **headers)

    def send(
        self,
        status: int,
        data: bytes,
        kind: str,
        cache: str = "no-store",
        **headers: str,
    ) -> None:
        self.send_response(status)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", cache)
        self.send_header("X-Content-Type-Options", "nosniff")
        for name, value in headers.items():
            self.send_header(name.replace("_", "-"), value)
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, *args):
        """요청마다 남는 기본 기록은 끈다. 필요한 것만 직접 적는다."""
