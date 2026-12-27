"""판정이 맞았는지 이용자의 의견을 저장한다."""

import json
from datetime import datetime, timezone

import shots
from web import JsonHandler


class handler(JsonHandler):
    def do_POST(self):
        if not self.allowed("APP_TOKEN"):
            return
        body = self.body(1_000)
        if body is None:
            return
        try:
            label = json.loads(body)
            shot_id, right = label["id"], label["right"]
        except (ValueError, KeyError, TypeError):
            shot_id, right = None, None
        if not shots.is_id(shot_id) or not isinstance(right, bool):
            return self.reply(400, {"error": "의견을 읽지 못했습니다"})
        now = datetime.now(timezone.utc).isoformat()
        try:
            shots.save_json(shot_id, "label", {"right": right, "at": now})
        except Exception as problem:
            print(f"의견 저장 실패: {type(problem).__name__}", flush=True)
            return self.reply(502, {"error": "의견을 저장하지 못했습니다"})
        self.reply(200, {"ok": True})
