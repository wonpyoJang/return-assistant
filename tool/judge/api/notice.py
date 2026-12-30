"""앱이 맡긴 사진의 답을 대신 기다렸다가, 문제가 있으면 푸시로 알린다.

보내는 모양은 docs/landing.md에 있다. 어떤 문제를 뭐라고
알릴지는 앱이 정하고, 여기서는 답과 같은 이름의 글을 그대로 보낸다.
기기 주소는 기다리는 동안만 들고 있고 저장하지 않는다.
"""

import json
import re
import time

import fcm
import push
import shots
import testset
from verdict import ISSUES
from web import JsonHandler

# 앱은 4초를 기다린 뒤 맡긴다. 더하면 앱이 늦은 답을 알리는 한도인 30초다.
WAIT_SECONDS = 26
# 목록 보기는 저장소의 월 한도를 쓰므로 자주 묻지 않는다.
CHECK_EVERY = 2
MAX_TITLE, MAX_BODY = 100, 300
# 앱이 os를 보내기 전에는 아이폰뿐이었다.
SENDERS = {None: push, "ios": push, "android": fcm}
# 어느 화면인지는 앱이 정한다. 다른 사이트의 주소만 막는다.
LINK = re.compile(r"/\w[\w/-]{0,99}", re.ASCII)


def _notices(value) -> dict[str, tuple[str, str]] | None:
    if not isinstance(value, dict) or not value:
        return None
    found = {}
    for issue, words in value.items():
        match words:
            case {"title": str(title), "body": str(body)} if (
                issue in ISSUES.values()
                and 0 < len(title) <= MAX_TITLE
                and 0 < len(body) <= MAX_BODY
            ):
                found[issue] = (title, body)
            case _:
                return None
    return found


def _wait_for_answer(shot_id: str) -> dict | None:
    """저장된 답. 끝내 오지 않으면 None이다."""
    until = time.monotonic() + WAIT_SECONDS
    while True:
        _, path = shots.load_one(shot_id).get("answer", (None, None))
        if path:
            return json.loads(shots.read(path))
        if time.monotonic() + CHECK_EVERY > until:
            return None
        time.sleep(CHECK_EVERY)


class handler(JsonHandler):
    def do_POST(self):
        if not self.allowed("APP_TOKEN"):
            return
        body = self.json_body(4_000)
        if body is None:
            return
        shot_id, device = body.get("id"), body.get("device")
        os, link = body.get("os"), body.get("link")
        sender = SENDERS.get(os) if os is None or isinstance(os, str) else None
        notices = _notices(body.get("notices"))
        if (
            not shots.is_id(shot_id)
            or not sender
            or not sender.is_device(device)
            or not notices
            or not (link is None or isinstance(link, str) and LINK.fullmatch(link))
        ):
            return self.reply(400, {"error": "내용을 읽지 못했습니다"})
        if not sender.is_ready():
            return self.reply(200, {"sent": False})
        try:
            answer = _wait_for_answer(shot_id)
            words = answer and notices.get(testset.found(answer["check"]))
            sent = bool(words) and sender.send(device, shot_id, *words, link)
        except Exception as problem:
            # 까닭에 기기 주소가 섞일 수 있어 종류만 적는다.
            print(f"푸시 실패: {type(problem).__name__}", flush=True)
            sent = False
        self.reply(200, {"sent": sent})
