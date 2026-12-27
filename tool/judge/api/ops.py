"""운영팀이 확인할 사진을 보고 판정하는 화면과 로그인."""

import json
import secrets
import time
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import parse_qs, urlsplit

import shots
import staff

PAGE = Path(__file__).resolve().parent.parent / "ops.html"
PAGE_SIZE = 20


def _answer(path: str | None) -> dict:
    answer = json.loads(shots.read(path)) if path else {}
    return {
        "check": answer.get("check"),
        "seconds": answer.get("seconds"),
        "takenAt": answer.get("taken_at"),
    }


def _item(entry, last: set[str]) -> dict:
    shot_id, shot, why = entry
    path = shot.get("answer", (None, None))[1]
    return {**_brief(shot_id, shot, why, last), **_answer(path)}


def _brief(shot_id: str, shot: dict, why: list[str], last: set[str]) -> dict:
    """파일 이름만 보고 알 수 있는 것."""
    return {
        "id": shot_id,
        "why": why,
        "device": shots.device(shot),
        "result": shot.get("result", (None, None))[0],
        "label": shot.get("label", (None, None))[0],
        "verdict": shot.get("review", (None, None))[0],
        "action": shots.action(shot),
        "last": shot_id in last,
    }


def list_returns() -> list[list[dict]]:
    """새것부터, 한 건은 찍은 순서대로 묶은 사진들.

    번호를 보내지 않던 때의 사진은 한 장을 한 건으로 본다. 전부 한 번에
    보여 주려고 사진마다 파일을 읽지 않는다.
    """
    returns: dict[str, list[dict]] = {}
    found = shots.load_all()
    last = shots.last_of_returns(found)
    for shot_id, shot in sorted(found.items()):
        kind, path = shot.get("answer", ("none", None))
        return_id, _ = shot.get("return", (None, None))
        brief = _brief(shot_id, shot, shots.why_check(shot_id, shot), last)
        file = path and path.rsplit("/", 1)[1]
        returns.setdefault(return_id or shot_id, []).append(
            {**brief, "kind": kind or "unknown", "file": file}
        )
    return sorted(returns.values(), key=lambda one: one[-1]["id"])[::-1]


def list_items(name: str, before: str, device: str = "") -> dict:
    """todo는 오래된 것부터, all과 done은 새것부터. before보다 앞선 것만."""
    everything, todo, reviewed = [], [], []
    found = shots.load_all()
    last = shots.last_of_returns(found)
    for shot_id, shot in sorted(found.items()):
        why = shots.why_check(shot_id, shot)
        everything.append((shot_id, shot, why))
        if "review" in shot:
            reviewed.append((shot_id, shot, why))
        elif why:
            todo.append((shot_id, shot, why))
    chosen = {"all": everything[::-1], "done": reviewed[::-1], "todo": todo}[name]
    devices = Counter(shots.device(shot) for _, shot, _ in chosen)
    if device:
        chosen = [e for e in chosen if shots.device(e[1]) == device]
    if before:
        chosen = [entry for entry in chosen if entry[0] < before]
    with ThreadPoolExecutor(max_workers=8) as pool:
        items = list(pool.map(lambda e: _item(e, last), chosen[:PAGE_SIZE]))
    return {
        "items": items,
        "more": len(chosen) > PAGE_SIZE,
        "all": len(everything),
        "todo": len(todo),
        "done": len(reviewed),
        "fixes": sum(shots.needs_fix(found[shot_id]) for shot_id in last),
        "devices": devices,
    }


class handler(staff.StaffHandler):
    def do_GET(self):
        query = parse_qs(urlsplit(self.path).query)
        if not query:
            return self._page()
        self.safely(lambda: self._get(query))

    def _get(self, query: dict) -> None:
        if "me" in query:
            return self._me()
        if not self.need("review"):
            return
        photo = query.get("photo", [""])[0]
        if shots.is_id(photo):
            jpeg = shots.read(f"{shots.folder(photo)}/photo.jpg")
            return self.send(200, jpeg, "image/jpeg", "private, max-age=3600")
        answer = query.get("answer", [""])[0]
        if shots.is_id(answer):
            file = query.get("file", [""])[0]
            if not shots.is_answer(file):
                return self.reply(400, {"error": "답을 찾지 못했습니다"})
            path = f"{shots.folder(answer)}/{file}"
            return self.reply(200, _answer(path))
        name = query.get("list", [""])[0]
        if name == "returns":
            return self.reply(200, {"returns": list_returns()})
        if name in ("all", "todo", "done"):
            before = query.get("before", [""])[0]
            device = query.get("device", [""])[0]
            return self.reply(200, list_items(name, before, device))
        self.reply(404, {"error": "없는 주소"})

    def _me(self) -> None:
        if not self.known():
            return
        label, can = staff.ROLES[self.account["role"]]
        me = {
            "username": self.username,
            "name": self.account["name"],
            "role": label,
            "can": can,
            "mustChange": self.account["temporary"],
        }
        self.reply(200, me)

    def do_POST(self):
        body = self.json_body()
        if body is not None:
            self.safely(lambda: self._post(body))

    def _post(self, body: dict) -> None:
        if "username" in body:
            return self._sign_in(body["username"], body.get("password"))
        if "logout" in body:
            return self.reply_session("", 0)
        if "newPassword" in body:
            return self._change_password(body)
        if "action" in body:
            return self._act(body.get("id"), body["action"])
        self._review(body.get("id"), body.get("verdict"))

    def _sign_in(self, username, password) -> None:
        # Vercel이 이 값을 직접 채우므로 보낸 쪽이 속일 수 없다.
        ip = self.headers.get("X-Forwarded-For", "")
        try:
            account = staff.sign_in(username, password, ip)
        except staff.Refused as reason:
            return self.reply(401, {"error": str(reason)})
        self._start_session(username, account)

    def _start_session(self, username: str, account: dict) -> None:
        session = staff.new_session(username, account, time.time())
        self.reply_session(session, staff.SESSION_SECONDS)

    def _change_password(self, body: dict) -> None:
        if not self.known():
            return
        staff.change_password(
            self.username, body.get("password"), body["newPassword"]
        )
        account = staff.load()[1]["accounts"][self.username]
        self._start_session(self.username, account)

    def _review(self, shot_id, verdict) -> None:
        if not self.need("review"):
            return
        if not shots.is_id(shot_id) or verdict not in shots.VERDICTS:
            return self.reply(400, {"error": "판정을 읽지 못했습니다"})
        if not self.can("fix") and shots.is_reviewed(shot_id):
            return self.reply(403, {"error": "끝난 판정은 고칠 수 없습니다"})
        now = datetime.now(timezone.utc).isoformat()
        note = {"at": now, "by": self.username}
        shots.save(shot_id, "review", verdict, note)
        self.reply(200, {"ok": True})

    def _act(self, shot_id, action) -> None:
        if not self.need("review"):
            return
        if not shots.is_id(shot_id) or action not in tuple(shots.NEXT_ACTIONS):
            return self.reply(400, {"error": "조치를 읽지 못했습니다"})
        # 맡기는 것 말고는 끝내거나 되돌리는 일이라 책임자만 한다.
        if action != "assigned" and not self.need("settle"):
            return
        shot = shots.load_all(f"{shots.folder(shot_id)}/").get(shot_id, {})
        verdict, _ = shot.get("review", (None, None))
        if verdict not in shots.FIX_HOURS:
            return self.reply(409, {"error": "조치할 판정이 아닙니다"})
        if action not in shots.NEXT_ACTIONS[shots.action(shot)]:
            return self.reply(
                409, {"error": "이미 바뀐 건입니다. 새로 고쳐 주세요"}
            )
        now = datetime.now(timezone.utc).isoformat()
        note = {"at": now, "by": self.username}
        shots.save(shot_id, "action", action, note)
        self.reply(200, {"ok": True})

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
