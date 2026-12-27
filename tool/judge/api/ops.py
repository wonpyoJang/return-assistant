"""운영팀이 확인할 사진을 보고 판정하는 화면."""

import hashlib
import hmac
import json
import os
import secrets
import time
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from http.cookies import CookieError, SimpleCookie
from pathlib import Path
from urllib.parse import parse_qs, urlsplit

import shots
from web import JsonHandler

PAGE = Path(__file__).resolve().parent.parent / "ops.html"
SESSION_SECONDS = 8 * 60 * 60
PAGE_SIZE = 20


def _sign(password: str, until: str) -> str:
    return hmac.new(password.encode(), until.encode(), hashlib.sha256).hexdigest()


def new_session(password: str, now: float) -> str:
    until = str(int(now) + SESSION_SECONDS)
    return f"{until}.{_sign(password, until)}"


def session_ok(password: str, session: str, now: float) -> bool:
    until, _, sign = session.partition(".")
    return (
        until.isdecimal()
        and hmac.compare_digest(sign.encode(), _sign(password, until).encode())
        and now < int(until)
    )


def _item(entry) -> dict:
    shot_id, shot, why = entry
    path = shot.get("answer", (None, None))[1]
    answer = json.loads(shots.read(path)) if path else {}
    return {
        "id": shot_id,
        "why": why,
        "check": answer.get("check"),
        "seconds": answer.get("seconds"),
        "takenAt": answer.get("taken_at"),
        "label": shot.get("label", (None, None))[0],
        "verdict": shot.get("review", (None, None))[0],
    }


def list_items(done: bool) -> dict:
    todo, reviewed = [], []
    for shot_id, shot in sorted(shots.load_all().items()):
        why = shots.why_check(shot_id, shot)
        if "review" in shot:
            reviewed.append((shot_id, shot, why))
        elif why:
            todo.append((shot_id, shot, why))
    chosen = reviewed[::-1] if done else todo
    with ThreadPoolExecutor(max_workers=8) as pool:
        items = list(pool.map(_item, chosen[:PAGE_SIZE]))
    return {"items": items, "todo": len(todo), "done": len(reviewed)}


class handler(JsonHandler):
    def _signed_in(self) -> bool:
        password = os.environ.get("OPS_PASSWORD")
        try:
            cookie = SimpleCookie(self.headers.get("Cookie", "")).get("ops")
        except CookieError:
            cookie = None
        if password and cookie:
            return session_ok(password, cookie.value, time.time())
        return False

    def do_GET(self):
        query = parse_qs(urlsplit(self.path).query)
        if not query:
            return self._page()
        if not self._signed_in():
            return self.reply(401, {"error": "로그인이 필요합니다"})
        photo = query.get("photo", [""])[0]
        try:
            if shots.is_id(photo):
                jpeg = shots.read(f"{shots.folder(photo)}/photo.jpg")
                return self.send(
                    200, jpeg, "image/jpeg", "private, max-age=3600"
                )
            if query.get("list") in (["todo"], ["done"]):
                return self.reply(200, list_items(query["list"] == ["done"]))
        except Exception as problem:
            print(f"운영 화면 실패: {type(problem).__name__}", flush=True)
            return self.reply(502, {"error": "저장소를 읽지 못했습니다"})
        self.reply(404, {"error": "없는 주소"})

    def do_POST(self):
        body = self.json_body()
        if body is None:
            return
        if "password" in body:
            return self._sign_in(body["password"])
        if not self._signed_in():
            return self.reply(401, {"error": "로그인이 필요합니다"})
        shot_id, verdict = body.get("id"), body.get("verdict")
        if not shots.is_id(shot_id) or verdict not in shots.VERDICTS:
            return self.reply(400, {"error": "판정을 읽지 못했습니다"})
        now = datetime.now(timezone.utc).isoformat()
        try:
            shots.save(shot_id, "review", verdict, {"at": now})
        except Exception as problem:
            print(f"판정 저장 실패: {type(problem).__name__}", flush=True)
            return self.reply(502, {"error": "판정을 저장하지 못했습니다"})
        self.reply(200, {"ok": True})

    def _sign_in(self, sent) -> None:
        password = os.environ.get("OPS_PASSWORD")
        if (
            not password
            or not isinstance(sent, str)
            or not hmac.compare_digest(sent.encode(), password.encode())
        ):
            return self.reply(401, {"error": "비밀번호가 다릅니다"})
        session = new_session(password, time.time())
        cookie = (
            f"ops={session}; Max-Age={SESSION_SECONDS}; Path=/;"
            " HttpOnly; Secure; SameSite=Strict"
        )
        self.reply(200, {"ok": True}, Set_Cookie=cookie)

    def _page(self) -> None:
        nonce = secrets.token_urlsafe(16)
        html = PAGE.read_text().replace("NONCE", nonce)
        policy = (
            f"default-src 'none'; script-src 'nonce-{nonce}';"
            f" style-src 'nonce-{nonce}'; img-src 'self'; connect-src 'self';"
            " base-uri 'none'; form-action 'none'; frame-ancestors 'none'"
        )
        self.send(
            200,
            html.encode(),
            "text/html; charset=utf-8",
            Content_Security_Policy=policy,
            Referrer_Policy="no-referrer",
        )
