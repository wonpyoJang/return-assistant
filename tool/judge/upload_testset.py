"""정답을 아는 사진 묶음을 비공개 저장소에 올린다. 관리 화면의 AI 시험이 쓴다."""

import argparse
import base64
import json
from pathlib import Path

from vercel.blob import sync as blob

import testset
from judge import prepare

# 지난 채점 때 쓴 이름을 앱의 문제 이름으로 바꾼다. other는 정답이 아니다.
WANTS = {
    "ok": "ok",
    "tactile_paving": "tactile",
    "crosswalk": "crosswalk",
    "missing": "missing",
}


def read(folder: Path) -> list[tuple[dict, bytes]]:
    """folder/items.json의 [{name, sent, want}]와 사진을 읽는다."""
    found = []
    for item in json.loads((folder / "items.json").read_text()):
        if not testset.NAME.fullmatch(item["name"]):
            raise SystemExit(f"쓸 수 없는 이름: {item['name']}")
        want = [WANTS[label] for label in item["want"] if label in WANTS]
        photo = folder / "sent" / Path(item["sent"]).name
        jpeg = base64.b64decode(prepare(photo))
        found.append(({"name": item["name"], "want": want}, jpeg))
    return found


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--send", action="store_true", help="실제로 올린다")
    args = parser.parse_args()

    photos = read(args.folder)
    graded = sum(bool(item["want"]) for item, _ in photos)
    size = sum(len(jpeg) for _, jpeg in photos) / 1_000_000
    print(f"사진 {len(photos)}장(정답 있음 {graded}장), {size:.1f}MB")
    if not args.send:
        print("아직 올리지 않았습니다. 올리려면 --send를 붙이세요.")
        return
    options = {"access": "private", "allow_overwrite": True}
    for item, jpeg in photos:
        path = f"testset/photos/{item['name']}.jpg"
        blob.put_blob(path, jpeg, content_type="image/jpeg", **options)
    items = json.dumps([item for item, _ in photos]).encode()
    blob.put_blob(
        "testset/items.json", items, content_type="application/json", **options
    )
    print("올렸습니다.")


if __name__ == "__main__":
    main()
