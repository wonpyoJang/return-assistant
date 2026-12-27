"""정답을 아는 사진 묶음과, 그것으로 AI를 시험한 기록."""

import json
import re
import statistics
from datetime import datetime, timezone

from vercel.blob import sync as blob

APP_TIMEOUT = 4.0
NAME = re.compile(r"[a-z0-9-]{1,60}")
# 앱이 문제를 알리는 순서와 같다.
ISSUES = {
    "on_tactile": "tactile",
    "blocks_crosswalk": "crosswalk",
    "on_road": "road",
    "fallen": "fallen",
}
FOUND = ("ok", *ISSUES.values(), "missing", "unsure", "none")
KEEP_RUNS = 10


def found(check: dict | None) -> str:
    """앱이 이용자에게 하는 말을 기준으로 답을 하나로 줄인다."""
    if check is None:
        return "none"
    if not check["vehicle"]:
        return "missing"
    if not check["visible"]:
        return "unsure"
    return next((name for key, name in ISSUES.items() if check[key]), "ok")


def items() -> list[dict]:
    """[{name, want: [정답…]}]. 정답이 비어 있으면 채점하지 않는다."""
    data = blob.get_blob("testset/items.json", access="private").body
    return json.loads(data)


def photo(name: str) -> bytes:
    path = f"testset/photos/{name}.jpg"
    return blob.get_blob(path, access="private").body


def summary(items: list[dict], answers: dict[str, dict]) -> dict:
    graded = [
        (item["want"], answers[item["name"]])
        for item in items
        if item["want"] and item["name"] in answers
    ]
    good = [a for want, a in graded if want == ["ok"]]
    stops = (*ISSUES.values(), "missing")
    seconds = [answer["seconds"] for answer in answers.values()]
    return {
        "photos": len(answers),
        "graded": len(graded),
        "right": sum(a["found"] in want for want, a in graded),
        "good": len(good),
        "wronglyStopped": sum(a["found"] in stops for a in good),
        "noAnswer": sum(a["found"] == "none" for a in answers.values()),
        "median": round(statistics.median(seconds), 1),
        "late": sum(second > APP_TIMEOUT for second in seconds),
    }


def save_run(by: str, model: str, answers: dict[str, dict]) -> dict:
    now = datetime.now(timezone.utc)
    run = {
        "at": now.isoformat(),
        "by": by,
        "model": model,
        **summary(items(), answers),
        "answers": answers,
    }
    blob.put_blob(
        f"testset/runs/{now:%Y%m%dT%H%M%S%f}.json",
        json.dumps(run, ensure_ascii=False).encode(),
        access="private",
        content_type="application/json",
    )
    return run


def last_runs() -> list[dict]:
    paths = [file.pathname for file in blob.query_blobs(prefix="testset/runs/")]
    recent = sorted(paths)[::-1][:KEEP_RUNS]
    return [
        json.loads(blob.get_blob(path, access="private").body)
        for path in recent
    ]
