"""찍은 사진, Gemini의 답, 이용자의 의견을 비공개 저장소에 둔다.

한 번 찍을 때마다 shots/<달>/<번호>/ 아래에 파일을 하나씩 더한다.
"""

import json
import re
import secrets
from datetime import datetime, timedelta, timezone

from vercel.blob import sync as blob

# 무료 저장소는 한도를 넘으면 30일 동안 잠긴다. 그 전에 우리가 멈춘다.
MONTHLY_LIMIT = 400
KEEP = timedelta(days=30)
SHOT_ID = re.compile(r"\d{8}T\d{6}-[0-9a-f]{8}")


def new_id(now: datetime) -> str:
    utc = now.astimezone(timezone.utc)
    return f"{utc:%Y%m%dT%H%M%S}-{secrets.token_hex(4)}"


def is_id(text) -> bool:
    return isinstance(text, str) and SHOT_ID.fullmatch(text) is not None


def month_of(shot_id: str) -> str:
    return f"{shot_id[:4]}-{shot_id[4:6]}"


def folder(shot_id: str) -> str:
    return f"shots/{month_of(shot_id)}/{shot_id}"


def month_is_full(month: str) -> bool:
    files = blob.query_blobs(prefix=f"shots/{month}/")
    taken = sum(file.pathname.endswith("/photo.jpg") for file in files)
    return taken >= MONTHLY_LIMIT


def save_photo(shot_id: str, jpeg: bytes) -> None:
    blob.put_blob(
        f"{folder(shot_id)}/photo.jpg",
        jpeg,
        access="private",
        content_type="image/jpeg",
    )


def save_json(shot_id: str, name: str, value: dict) -> None:
    blob.put_blob(
        f"{folder(shot_id)}/{name}.json",
        json.dumps(value, ensure_ascii=False).encode(),
        access="private",
        content_type="application/json",
        allow_overwrite=True,
    )


def delete_old(now: datetime) -> int:
    old = [
        file.pathname
        for file in blob.query_blobs(prefix="shots/")
        if now - file.uploaded_at > KEEP
    ]
    for start in range(0, len(old), 1000):
        blob.delete_blob(old[start : start + 1000])
    return len(old)
