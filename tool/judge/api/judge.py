"""사진을 받아 Gemini에 묻고, 답을 보낸 뒤 사진과 답을 저장한다."""

import base64
import io
import time
from concurrent.futures import ThreadPoolExecutor
from contextvars import copy_context
from datetime import datetime, timezone

import issues
import shots
from check import MODEL, ask
from judge import Stopped, connect, prepare
from web import JsonHandler

# Vercel은 4.5MB가 넘는 요청을 받지 않는다.
MAX_BYTES = 4_000_000
# 답을 보낸 뒤 저장이 끝나기를 기다리는 시간. 함수가 끝나면 Vercel이 남은
# 일을 멈출 수 있어, 답을 보냈어도 저장을 마칠 때까지 끝내지 않는다.
STORE_SECONDS = 1.5

# 저장은 기다리는 일이라 CPU를 쓰지 않는다. 적으면 한꺼번에 몰렸을 때 줄이
# 밀려 STORE_SECONDS 안에 끝나지 못한다.
_pool = ThreadPoolExecutor(max_workers=32)
_client = None
_full_month = None
# 장수를 세는 것도 저장소 한도를 쓰므로 10분에 한 번만 센다.
COUNT_EVERY = 600
_counted_at = None
_awake = False


def _sent_at(text: str | None) -> float | None:
    """앱이 사진을 보내기 시작한 때(1970년부터 센 밀리초)."""
    if text and text.isascii() and text.isdecimal() and len(text) == 13:
        return int(text) / 1000
    return None


def _save_photo(shot_id: str, jpeg: bytes) -> float:
    started = time.monotonic()
    shots.save_photo(shot_id, jpeg)
    return time.monotonic() - started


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
        global _client, _full_month, _counted_at, _awake
        arrived, started = time.time(), time.monotonic()
        first, _awake = not _awake, True
        if not self.allowed("APP_TOKEN"):
            return
        photo = self.body(MAX_BYTES)
        if photo is None:
            return
        try:
            data = prepare(io.BytesIO(photo))
        except Exception:
            return self.reply(400, {"error": "사진을 읽지 못했습니다"})
        prepared = time.monotonic()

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
        photo_job = _start(_save_photo, shot_id, jpeg)
        _client = _client or connect()
        answer, seconds, error, status = None, 0.0, "", 200
        failures = []
        try:
            answer, seconds, error = ask(
                _client, data, on_failure=failures.append
            )
        except Stopped as reason:
            print(f"멈춤: {reason}", flush=True)
            error, status = "Gemini가 거절했습니다", 502

        found = answer and answer.model_dump()
        result = {
            **issues.reply(found),
            # version 2를 모르는 앱이 읽는다.
            "check": found,
            "seconds": round(seconds, 1),
            "error": error,
        }
        # 여기까지 저장에 실패했으면 번호를 주지 않아 의견을 받지 않는다.
        lost = photo_job.done() and photo_job.exception() is not None
        try:
            self.reply(status, {**result, "id": None if lost else shot_id})
            self.wfile.flush()
        except OSError:
            print("답을 받을 앱이 이미 끊었다", flush=True)
        replied = time.monotonic()

        photo_saved, photo_seconds = _done("사진 저장", photo_job)
        sent = _sent_at(self.headers.get("X-Sent-At"))
        times = {
            "first": first,
            "upload": sent and round(arrived - sent, 2),
            "prepare": round(prepared - started, 2),
            "ask": round(seconds, 2),
            "server": round(replied - started, 2),
            "save_photo": round(photo_seconds, 2) if photo_saved else None,
        }
        record = {
            **result,
            "model": MODEL,
            "taken_at": now.isoformat(),
            "times": times,
            # 구글이 쓴 글이라 앱에는 보내지 않고 기록에만 둔다.
            "failures": failures,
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
        _done("답 저장", answer_job)
