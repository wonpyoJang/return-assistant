"""사진을 받아 Gemini에 묻고, 사진과 답을 저장한다."""

import base64
import io
import time
from concurrent.futures import ThreadPoolExecutor
from contextvars import copy_context
from datetime import datetime, timezone

import shots
from check import MODEL, PROMPT_ID, ask, to_check
from judge import Stopped, connect, prepare
from verdict import decide_result
from web import JsonHandler

# Vercel은 4.5MB가 넘는 요청을 받지 않는다.
MAX_BYTES = 4_000_000
# 앱은 4초까지만 기다린다. 저장이 느리면 저장을 포기하고 답부터 보낸다.
STORE_SECONDS = 1.5

_pool = ThreadPoolExecutor(max_workers=8)
_client = None
_full_month = None
# 장수를 세는 것도 저장소 한도를 쓰므로 10분에 한 번만 센다.
COUNT_EVERY = 600
_counted_at = None


def _start(job, *args):
    return _pool.submit(copy_context().run, job, *args)


def _done(name: str, future):
    """(끝났나, 결과). 저장소가 고장 나도 판정은 이어 간다."""
    try:
        return True, future.result(timeout=STORE_SECONDS)
    except Exception as problem:
        print(f"{name} 실패: {type(problem).__name__}", flush=True)
        return False, None


class handler(JsonHandler):
    def do_GET(self):
        """앱을 열 때 불러 서버를 미리 깨운다."""
        if self.allowed("APP_TOKEN"):
            self.reply(200, {"ok": True})

    def do_POST(self):
        global _client, _full_month, _counted_at
        if not self.allowed("APP_TOKEN"):
            return
        photo = self.body(MAX_BYTES)
        if photo is None:
            return
        try:
            data = prepare(io.BytesIO(photo))
        except Exception:
            return self.reply(400, {"error": "사진을 읽지 못했습니다"})

        now = datetime.now(timezone.utc)
        # 답이 늦어도 앱이 결과를 이어 적을 수 있게 앱이 번호를 정한다.
        shot_id = self.headers.get("X-Shot-Id") or shots.new_id(now)
        if not shots.is_id(shot_id):
            return self.reply(400, {"error": "사진 번호가 이상합니다"})
        month = shots.month_of(shot_id)
        if month == _full_month:
            return self.reply(429, {"error": "이번 달 장수를 다 썼습니다"})

        # 장수를 세고 나서 물으면 0.7초쯤 늦어진다. 함께 하고 다음 요청부터
        # 막는다. 한도를 조금 넘을 수 있어 한도를 넉넉히 낮게 잡았다.
        count_job = None
        if _counted_at is None or time.monotonic() - _counted_at > COUNT_EVERY:
            count_job = _start(shots.month_is_full, month)
        jpeg = base64.b64decode(data)
        photo_job = _start(shots.save_photo, shot_id, jpeg)
        _client = _client or connect()
        seen, seconds, error, status = None, 0.0, "", 200
        try:
            seen, seconds, error = ask(_client, data)
        except Stopped as reason:
            print(f"멈춤: {reason}", flush=True)
            error, status = "Gemini가 거절했습니다", 502

        check = seen and to_check(seen).model_dump()
        result = {
            "check": check,
            "seconds": round(seconds, 1),
            "error": error,
        }
        # 앱에는 보내지 않는다. 앱이 쓰기 시작하면 바꾸기 어려운 약속이 된다.
        record = {
            **result,
            "seen": seen and seen.model_dump(),
            "judged": seen and decide_result(check, seen.direction).model_dump(),
            "model": MODEL,
            "prompt": PROMPT_ID,
            "taken_at": now.isoformat(),
        }
        answer_job = _start(
            shots.save_answer,
            shot_id,
            self.headers.get("X-Return-Id"),
            result["check"],
            record,
        )
        if count_job:
            counted, full = _done("장수 확인", count_job)
            _counted_at = time.monotonic() if counted else None
            _full_month = month if full else None
        photo_saved, _ = _done("사진 저장", photo_job)
        answer_saved, _ = _done("답 저장", answer_job)
        saved = photo_saved and answer_saved
        self.reply(status, {**result, "id": shot_id if saved else None})
