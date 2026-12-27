"""사진을 받아 Gemini에 묻고, 사진과 답을 저장한다."""

import base64
import io
from concurrent.futures import ThreadPoolExecutor
from contextvars import copy_context
from datetime import datetime, timezone

import shots
from check import MODEL, ask
from judge import Stopped, connect, prepare
from web import JsonHandler

# Vercel은 4.5MB가 넘는 요청을 받지 않는다.
MAX_BYTES = 4_000_000
# 앱은 4초까지만 기다린다. 저장이 느리면 저장을 포기하고 답부터 보낸다.
STORE_SECONDS = 1.5

_pool = ThreadPoolExecutor(max_workers=8)
_client = None
_full_month = None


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
        global _client, _full_month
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
        shot_id = shots.new_id(now)
        month = shots.month_of(shot_id)
        if month == _full_month:
            return self.reply(429, {"error": "이번 달 장수를 다 썼습니다"})

        # 장수를 세고 나서 물으면 0.7초쯤 늦어진다. 함께 하고 다음 요청부터
        # 막는다. 한도를 한두 장 넘을 수 있어 한도를 넉넉히 낮게 잡았다.
        count_job = _start(shots.month_is_full, month)
        jpeg = base64.b64decode(data)
        photo_job = _start(shots.save_photo, shot_id, jpeg)
        _client = _client or connect()
        answer, seconds, error, status = None, 0.0, "", 200
        try:
            answer, seconds, error = ask(_client, data)
        except Stopped as reason:
            print(f"멈춤: {reason}", flush=True)
            error, status = "Gemini가 거절했습니다", 502

        result = {
            "check": answer and answer.model_dump(),
            "seconds": round(seconds, 1),
            "error": error,
        }
        record = {**result, "model": MODEL, "taken_at": now.isoformat()}
        answer_job = _start(shots.save_json, shot_id, "answer", record)
        _, full = _done("장수 확인", count_job)
        if full:
            _full_month = month
        photo_saved, _ = _done("사진 저장", photo_job)
        answer_saved, _ = _done("답 저장", answer_job)
        saved = photo_saved and answer_saved
        self.reply(status, {**result, "id": shot_id if saved else None})
