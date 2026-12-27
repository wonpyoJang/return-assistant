"""사진을 찍은 뒤 앱에서 생긴 일을 적는다.

이용자의 의견은 {"id", "right"}, 반납이 끝난 모습은 {"id", "result"}로 온다.
"""

from datetime import datetime, timezone

import shots
from web import JsonHandler


def _read(body: dict) -> tuple[str, str] | None:
    match body:
        case {"right": bool(right)}:
            return "label", "right" if right else "wrong"
        case {"result": str(result)} if result in shots.RESULTS:
            return "result", result
    return None


class handler(JsonHandler):
    def do_POST(self):
        if not self.allowed("APP_TOKEN"):
            return
        body = self.json_body()
        if body is None:
            return
        shot_id, what = body.get("id"), _read(body)
        if not shots.is_id(shot_id) or what is None:
            return self.reply(400, {"error": "내용을 읽지 못했습니다"})
        now = datetime.now(timezone.utc).isoformat()
        try:
            shots.save(shot_id, *what, {"at": now})
        except Exception as problem:
            print(f"{what[0]} 저장 실패: {type(problem).__name__}", flush=True)
            return self.reply(502, {"error": "저장하지 못했습니다"})
        self.reply(200, {"ok": True})
