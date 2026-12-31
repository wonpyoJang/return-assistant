"""관리자 계정과 역할. 누가 무엇을 할 수 있는지는 ROLES에서만 정한다.

계정은 staff/00000012.json처럼 바뀔 때마다 번호가 하나 큰 새 파일로 남긴다.
같은 파일을 덮어쓰면 옛 내용이 잠시 읽혀 정지한 계정이 되살아날 수 있다.
"""

import hashlib
import hmac
import json
import os
import re
import secrets
import time
from datetime import datetime, timezone
from http.cookies import CookieError, SimpleCookie

from vercel.blob import BlobNotFoundError
from vercel.blob import sync as blob

from web import JsonHandler

ROLES = {
    "field": ("현장 담당", ("field",)),
    "reviewer": ("확인 담당", ("review",)),
    "manager": ("운영 책임자", ("review", "rejudge", "settle")),
    "sysadmin": (
        "시스템 관리자",
        ("review", "rejudge", "settle", "accounts", "tests"),
    ),
}
# 저장소에 없는 계정이다. 비밀번호가 OPS_PASSWORD라서 다른 관리자가 모두
# 잠겨도 들어올 수 있고, 화면에서 정지하거나 바꿀 수 없다.
ROOT = "admin"
USERNAME = re.compile(r"[a-z][a-z0-9_-]{2,29}")
SESSION_SECONDS = 8 * 60 * 60
MIN_PASSWORD = 12
KEEP_LOG = 200
KEEP_FILES = 20
# 정지나 역할 변경이 다른 서버 인스턴스에 퍼지는 데 걸리는 가장 긴 시간.
FRESH_SECONDS = 10
MAX_FAILS = 5
LOCK_SECONDS = 15 * 60

_seen: tuple[int, dict] | None = None
_seen_at = 0.0
_fails: dict[tuple[str, str], tuple[int, float]] = {}


class Refused(Exception):
    """이용자에게 그대로 보여 줄 까닭."""


def _path(number: int) -> str:
    return f"staff/{number:08d}.json"


def _exists(number: int) -> bool:
    try:
        blob.head_blob(_path(number))
    except BlobNotFoundError:
        return False
    return True


def load(fresh: bool = False) -> tuple[int, dict]:
    """(마지막 번호, 내용). 목록 보기는 한도가 작아 처음 한 번만 쓴다."""
    global _seen, _seen_at
    now = time.monotonic()
    if _seen and not fresh and now - _seen_at < FRESH_SECONDS:
        return _seen
    if _seen is None:
        paths = [file.pathname for file in blob.query_blobs(prefix="staff/")]
        number = max((int(path[6:14]) for path in paths), default=0)
    else:
        number = _seen[0]
        while _exists(number + 1):
            number += 1
    if _seen is None or number != _seen[0]:
        state = {"accounts": {}, "log": []}
        if number:
            data = blob.get_blob(_path(number), access="private").body
            state = json.loads(data)
        _seen = number, state
    _seen_at = now
    return _seen


def field_workers() -> dict[str, str]:
    """맡길 수 있는 {아이디: 이름}."""
    return {
        username: account["name"]
        for username, account in sorted(load()[1]["accounts"].items())
        if account["role"] == "field" and not account["suspended"]
    }


def change(by: str, what: str, target: str, edit) -> None:
    """edit(accounts)로 고치고 누가 무엇을 했는지와 함께 새 파일로 남긴다."""
    global _seen, _seen_at
    number, state = load(fresh=True)
    state = json.loads(json.dumps(state))
    edit(state["accounts"])
    at = datetime.now(timezone.utc).isoformat()
    entry = {"at": at, "by": by, "what": what, "target": target}
    state["log"] = [entry, *state["log"]][:KEEP_LOG]
    try:
        blob.put_blob(
            _path(number + 1),
            json.dumps(state, ensure_ascii=False).encode(),
            access="private",
            content_type="application/json",
        )
    except Exception:
        if _exists(number + 1):
            raise Refused("다른 사람이 먼저 바꿨습니다. 다시 해 주세요") from None
        raise
    _seen, _seen_at = (number + 1, state), time.monotonic()
    if number > KEEP_FILES:
        blob.delete_blob([_path(number - KEEP_FILES)])


def _hash(password: str, salt: str) -> str:
    return hashlib.scrypt(
        password.encode(), salt=bytes.fromhex(salt), n=2**14, r=8, p=1
    ).hex()


def _set_password(account: dict, password: str, temporary: bool) -> None:
    account["salt"] = secrets.token_hex(16)
    account["hash"] = _hash(password, account["salt"])
    account["temporary"] = temporary
    # 번호가 달라지면 전에 로그인한 곳이 모두 풀린다.
    account["session"] = account.get("session", 0) + 1


def _find(accounts: dict, username: str) -> dict:
    if username not in accounts:
        raise Refused("없는 계정입니다")
    return accounts[username]


def create(by: str, username, name, role) -> str:
    if not isinstance(username, str) or not USERNAME.fullmatch(username):
        raise Refused("아이디는 영어 소문자로 시작해 3~30자로 적어 주세요")
    if not isinstance(name, str) or not 0 < len(name.strip()) <= 30:
        raise Refused("이름은 1~30자로 적어 주세요")
    if role not in ROLES:
        raise Refused("없는 역할입니다")
    password = secrets.token_urlsafe(12)

    def edit(accounts):
        if username == ROOT or username in accounts:
            raise Refused("이미 있는 아이디입니다")
        account = {"name": name.strip(), "role": role, "suspended": False}
        _set_password(account, password, temporary=True)
        accounts[username] = account

    change(by, f"계정 만듦 ({ROLES[role][0]})", username, edit)
    return password


def manage(by: str, username, action, role=None) -> str | None:
    """계정 하나를 고친다. 비밀번호를 다시 만들면 새 비밀번호를 돌려준다."""
    if username == by:
        raise Refused("자기 계정은 여기서 바꿀 수 없습니다")
    if not isinstance(username, str) or username == ROOT:
        raise Refused("바꿀 수 없는 계정입니다")
    password = secrets.token_urlsafe(12) if action == "reset" else None

    def edit(accounts):
        account = _find(accounts, username)
        if action == "role":
            account["role"] = role
        elif action == "reset":
            _set_password(account, password, temporary=True)
        elif action == "logout":
            account["session"] += 1
        else:
            account["suspended"] = action == "suspend"
            account["session"] += 1

    if action == "role":
        if role not in ROLES:
            raise Refused("없는 역할입니다")
        what = f"역할을 {ROLES[role][0]}(으)로 바꿈"
    else:
        what = {
            "suspend": "정지함",
            "resume": "정지를 풂",
            "reset": "비밀번호를 다시 만듦",
            "logout": "모든 곳에서 로그아웃시킴",
        }.get(action)
    if what is None:
        raise Refused("모르는 작업입니다")
    change(by, what, username, edit)
    return password


def change_password(username: str, old, new) -> None:
    if username == ROOT:
        raise Refused("이 계정은 set-ops-password.sh로 바꿉니다")
    if not isinstance(new, str) or not MIN_PASSWORD <= len(new) <= 100:
        raise Refused(f"새 비밀번호는 {MIN_PASSWORD}자 이상이어야 합니다")
    if new == old:
        raise Refused("지금 비밀번호와 다르게 정해 주세요")

    def edit(accounts):
        account = _find(accounts, username)
        if not isinstance(old, str) or not hmac.compare_digest(
            _hash(old, account["salt"]), account["hash"]
        ):
            raise Refused("지금 비밀번호가 다릅니다")
        _set_password(account, new, temporary=False)

    change(username, "비밀번호를 바꿈", username, edit)


def _root_password() -> str | None:
    return os.environ.get("OPS_PASSWORD")


def _root() -> dict:
    return {
        "name": "기본 관리자",
        "role": "sysadmin",
        "suspended": False,
        "temporary": False,
        "session": 0,
    }


def sign_in(username, password, ip: str) -> dict:
    """맞으면 계정을 돌려준다. 무엇이 틀렸는지는 알려 주지 않는다."""
    if not isinstance(username, str) or not isinstance(password, str):
        raise Refused("아이디나 비밀번호가 다릅니다")
    key, now = (username[:30], ip), time.monotonic()
    fails, since = _fails.get(key, (0, now))
    if now - since > LOCK_SECONDS:
        fails, since = 0, now
    if fails >= MAX_FAILS:
        raise Refused("여러 번 틀렸습니다. 15분 뒤에 다시 해 주세요")
    if username == ROOT:
        account, real = _root(), _root_password() or ""
        right = bool(real) and hmac.compare_digest(
            password.encode(), real.encode()
        )
    else:
        account = load()[1]["accounts"].get(username)
        # 없는 아이디도 똑같이 계산해, 걸린 시간으로 알아내지 못하게 한다.
        salt = account["salt"] if account else "00" * 16
        made = _hash(password[:100], salt)
        right = account is not None and hmac.compare_digest(
            made, account["hash"]
        )
    if not right:
        if len(_fails) > 1000:
            _fails.clear()
        _fails[key] = fails + 1, since
        raise Refused("아이디나 비밀번호가 다릅니다")
    if account["suspended"]:
        raise Refused("정지된 계정입니다. 시스템 관리자에게 물어보세요")
    _fails.pop(key, None)
    return account


def _sign(text: str) -> str:
    key = (_root_password() or "").encode()
    return hmac.new(key, text.encode(), hashlib.sha256).hexdigest()


def new_session(username: str, account: dict, now: float) -> str:
    until = int(now) + SESSION_SECONDS
    text = f"{username}.{account['session']}.{until}"
    return f"{text}.{_sign(text)}"


def who(session: str, now: float) -> tuple[str, dict] | None:
    """로그인한 (아이디, 계정). 정지되거나 로그아웃시킨 뒤면 None이다."""
    if not _root_password():
        return None
    text, _, sign = session.rpartition(".")
    if not hmac.compare_digest(sign.encode(), _sign(text).encode()):
        return None
    parts = text.split(".")
    if len(parts) != 3:
        return None
    username, number, until = parts
    if now >= int(until):
        return None
    if username == ROOT:
        return username, _root()
    # 방금 다른 인스턴스에서 바뀌었을 수 있으니, 다르면 새로 읽고 정한다.
    for fresh in (False, True):
        account = load(fresh)[1]["accounts"].get(username)
        if account and account["session"] == int(number):
            return None if account["suspended"] else (username, account)
    return None


class StaffHandler(JsonHandler):
    username = ""
    account: dict = {}

    def can(self, permission: str) -> bool:
        return permission in ROLES[self.account["role"]][1]

    def known(self) -> bool:
        """로그인했는지 본다. 아니면 401로 답한다."""
        try:
            cookie = SimpleCookie(self.headers.get("Cookie", "")).get("ops")
        except CookieError:
            cookie = None
        found = who(cookie.value, time.time()) if cookie else None
        if not found:
            self.reply(401, {"error": "로그인이 필요합니다"})
            return False
        self.username, self.account = found
        return True

    def need(self, permission: str) -> bool:
        """이 일을 해도 되는 사람인지 본다. 아니면 401이나 403으로 답한다."""
        if not self.known():
            return False
        if self.account["temporary"]:
            self.reply(403, {"error": "비밀번호를 먼저 바꿔 주세요"})
            return False
        if not self.can(permission):
            self.reply(403, {"error": "이 일을 할 수 없는 역할입니다"})
            return False
        return True

    def reply_session(self, session: str, seconds: int) -> None:
        cookie = (
            f"ops={session}; Max-Age={seconds}; Path=/;"
            " HttpOnly; Secure; SameSite=Strict"
        )
        self.reply(200, {"ok": True}, Set_Cookie=cookie)

    def safely(self, work) -> None:
        """거절은 까닭을 보이고, 저장소 고장은 종류만 기록한다."""
        try:
            work()
        except Refused as reason:
            self.reply(400, {"error": str(reason)})
        except Exception as problem:
            print(f"관리 화면 실패: {type(problem).__name__}", flush=True)
            self.reply(502, {"error": "저장소를 쓰지 못했습니다"})
