"""찍은 사진과 그 뒤에 생긴 일을 비공개 저장소에 둔다.

한 번 찍을 때마다 shots/<달>/<번호>/ 아래에 파일을 하나씩 더한다.
무료 저장소는 목록 보기와 저장을 한 달에 2,000번까지만 받는다. 목록 한 번으로
상태를 알 수 있게 이름에 결과를 적는다.
예: answer.<답>.<기기 종류>.<반납 번호>.json
    action.<조치>.<맡은 사람>.photo.json (photo는 옮긴 뒤 사진이 있을 때)
"""

import json
import re
import secrets
from datetime import datetime, timedelta, timezone

from vercel.blob import sync as blob

from verdict import Reason, Result, decide_result

# 한도를 넘으면 저장소가 30일 동안 잠긴다. 그 전에 우리가 멈춘다.
# 한 장에 많아야 네 번 저장하므로 300장이면 1,200번이다.
MONTHLY_LIMIT = 300
KEEP = timedelta(days=30)
SAMPLE_EVERY = 10
RETURN_ID = re.compile(r"[0-9a-f]{32}")
SHOT_ID = re.compile(r"\d{8}T\d{6}-[0-9a-f]{8}")
FILE = re.compile(
    r"(photo)\.jpg|(\w+)(?:\.(\w+)(?:\.([\w-]+)(?:\.(\w+))?)?)?\.json"
)
DEVICES = ("bicycle", "kickboard")

RESULTS = {
    "passed": None,
    "shadow": None,
    "noAnswer": "AI가 제때 답하지 못함",
    "unsure": "AI가 확신하지 못함",
    "skipped": "안내를 받고 그대로 반납",
    "stillBlocked": "다시 찍어도 같은 판정",
}
VERDICTS = (
    "ok",
    "tactile",
    "crosswalk",
    "road",
    "fallen",
    "unclear",
    "unrelated",
)
# 판정을 되돌렸다는 표시. 앞 판정 파일은 지우지 않고 남긴다.
TAKEN_BACK = "none"
# 현장에서 조치할 판정과, 반납한 때부터 센 기한(시간). 모두 가정이다.
FIX_HOURS = {"tactile": 1, "crosswalk": 1, "road": 1, "fallen": 3, "unclear": 3}
# 지금 조치 상태에서 옮겨 갈 수 있는 상태. 아무것도 안 했으면 open이다.
NEXT_ACTIONS = {
    "open": ("assigned", "moved", "gone"),
    "assigned": ("moved", "gone", "open"),
    "moved": ("open",),
    "gone": ("open",),
}


def new_id(now: datetime) -> str:
    utc = now.astimezone(timezone.utc)
    return f"{utc:%Y%m%dT%H%M%S}-{secrets.token_hex(4)}"


def is_id(text) -> bool:
    return isinstance(text, str) and SHOT_ID.fullmatch(text) is not None


def is_answer(filename: str) -> bool:
    match = FILE.fullmatch(filename)
    return match is not None and match[2] == "answer"


def month_of(shot_id: str) -> str:
    return f"{shot_id[:4]}-{shot_id[4:6]}"


def folder(shot_id: str) -> str:
    return f"shots/{month_of(shot_id)}/{shot_id}"


def month_is_full(month: str) -> bool:
    files = blob.query_blobs(prefix=f"shots/{month}/")
    taken = sum(file.pathname.endswith("/photo.jpg") for file in files)
    return taken >= MONTHLY_LIMIT


def answer_kind(check: dict | None) -> str:
    if check is None:
        return "none"
    judged = decide_result(check)
    if judged.result == Result.UNSURE:
        return "unsure"
    if Reason.MISSING in judged.reasons:
        return "missing"
    return "issue" if judged.reasons else "ok"


def save_photo(shot_id: str, jpeg: bytes) -> None:
    blob.put_blob(
        f"{folder(shot_id)}/photo.jpg",
        jpeg,
        access="private",
        content_type="image/jpeg",
    )


def save_after(shot_id: str, jpeg: bytes) -> None:
    """현장 담당이 옮긴 뒤 찍은 사진. 다시 열린 건이면 새 것으로 바꾼다."""
    blob.put_blob(
        f"{folder(shot_id)}/after.jpg",
        jpeg,
        access="private",
        content_type="image/jpeg",
        allow_overwrite=True,
    )


def save(shot_id: str, name: str, tag: str, value: dict) -> None:
    blob.put_blob(
        f"{folder(shot_id)}/{name}.{tag}.json",
        json.dumps(value, ensure_ascii=False).encode(),
        access="private",
        content_type="application/json",
        allow_overwrite=True,
    )


def save_answer(
    shot_id: str, return_id: str | None, check: dict | None, record: dict
) -> None:
    device = check["device"] if check and check["vehicle"] else "none"
    tag = f"{answer_kind(check)}.{device}"
    # 번호가 없거나 이상해도 판정과 저장은 그대로 한다.
    if return_id and RETURN_ID.fullmatch(return_id):
        tag += f".{return_id}"
    save(shot_id, "answer", tag, record)


def device(shot: dict) -> str:
    """자전거도 킥보드도 아니거나 종류를 묻기 전에 찍은 것은 unknown."""
    found, _ = shot.get("device", (None, None))
    return found if found in DEVICES else "unknown"


def is_reviewed(shot_id: str) -> bool:
    return "review" in load_one(shot_id)


def read(path: str) -> bytes:
    return blob.get_blob(path, access="private").body


def load_all(prefix: str = "shots/") -> dict[str, dict]:
    """{번호: {파일 종류: (결과, 경로)}}. 고쳐 적었으면 마지막 것을 쓴다."""
    found: dict[str, dict] = {}
    files = blob.query_blobs(prefix=prefix)
    for file in sorted(files, key=lambda file: file.uploaded_at):
        *_, shot_id, filename = file.pathname.split("/")
        match = FILE.fullmatch(filename)
        if match and is_id(shot_id):
            photo, name, tag, kind, return_id = match.groups()
            shot = found.setdefault(shot_id, {})
            shot[photo or name] = (tag, file.pathname)
            if name == "answer":
                shot["device"] = (kind, file.pathname)
                shot["return"] = (return_id, file.pathname)
            elif name == "action":
                shot["worker"] = (kind, file.pathname)
                shot["after"] = (return_id, file.pathname)
            elif name == "review" and tag == TAKEN_BACK:
                del shot["review"]
    return {key: shot for key, shot in found.items() if "photo" in shot}


def load_one(shot_id: str) -> dict:
    return load_all(f"{folder(shot_id)}/").get(shot_id, {})


def last_of_returns(found: dict[str, dict]) -> set[str]:
    """반납마다 마지막 사진. 다시 찍었으면 앞 사진은 옮기기 전 모습이다."""
    last = {}
    for shot_id, shot in sorted(found.items()):
        return_id, _ = shot.get("return", (None, None))
        last[return_id or shot_id] = shot_id
    return set(last.values())


def action(shot: dict) -> str:
    return shot.get("action", ("open", None))[0]


def worker(shot: dict) -> str | None:
    return shot.get("worker", (None, None))[0]


def needs_fix(shot: dict) -> bool:
    verdict, _ = shot.get("review", (None, None))
    return verdict in FIX_HOURS and action(shot) in ("open", "assigned")


def why_check(shot_id: str, shot: dict) -> list[str]:
    """사람이 봐야 하는 까닭. 비어 있으면 볼 필요가 없다."""
    kind, _ = shot.get("answer", ("none", None))
    result, _ = shot.get("result", (None, None))
    why = [RESULTS.get(result)]
    if result is None:
        # 앱이 결과를 보내지 못했어도 답만 보고 알 수 있는 것은 올린다.
        guess = {"none": "noAnswer", "unsure": "unsure"}.get(kind)
        why.append(RESULTS.get(guess))
    if shot.get("label", (None, None))[0] == "wrong":
        why.append("이용자가 틀렸다고 함")
    why = [reason for reason in why if reason]
    if not why and int(shot_id[-8:], 16) % SAMPLE_EVERY == 0:
        why.append("표본")
    return why


def delete_old(now: datetime) -> int:
    old = [
        file.pathname
        for file in blob.query_blobs(prefix="shots/")
        if now - file.uploaded_at > KEEP
    ]
    for start in range(0, len(old), 1000):
        blob.delete_blob(old[start : start + 1000])
    return len(old)
