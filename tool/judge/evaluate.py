"""정답을 아는 사진들로 판정의 정확도, 속도, 비용을 잰다."""

import argparse
import csv
import statistics
import time
from datetime import datetime, timezone
from pathlib import Path

from judge import Judged, Stopped, connect, judge
from score import APP_TIMEOUT, ISSUES, score

HERE = Path(__file__).parent
LABELS = ("ok", *ISSUES, "unclear")
SUFFIXES = {".jpg", ".jpeg", ".png", ".heic", ".webp"}
THRESHOLDS = (0.5, 0.7, 0.8, 0.9, 0.95)

# 유료일 때 100만 토큰당 달러 (입력, 출력). 2027-01-01부터의 가격.
PRICES = {
    "gemini-3.8-flash": (1.5, 7.5),
    "gemini-3.5-flash-lite": (0.3, 2.5),
}


def find_photos(root: Path) -> list[tuple[str, Path]]:
    return [
        (label, path)
        for label in LABELS
        for path in sorted((root / label).glob("*"))
        if path.suffix.lower() in SUFFIXES
    ]


def report(rows: list[tuple[str, Judged]], model: str) -> str:
    judged = [j for _, j in rows]
    seconds = [j.seconds for j in judged]
    late = sum(s > APP_TIMEOUT for s in seconds)
    failed = sum(j.result == "no_answer" for j in judged)
    lines = [
        f"모델 {model}, 사진 {len(rows)}장",
        f"걸린 시간: 중앙값 {statistics.median(seconds):.1f}초, "
        f"최대 {max(seconds):.1f}초, {APP_TIMEOUT:.0f}초 넘음 {late}장",
        f"답을 못 받음: {failed}장",
    ]
    if model in PRICES:
        price_in, price_out = PRICES[model]
        dollars = sum(
            j.input_tokens * price_in + j.output_tokens * price_out
            for j in judged
        ) / 1_000_000
        lines.append(
            f"유료라면: ${dollars:.4f} (한 장 ${dollars / len(rows):.4f})"
        )
    lines += ["", "확신 기준 | 잘 세웠는데 문제라고 함 | 잘못 세운 것을 찾음"]
    for threshold in THRESHOLDS:
        s = score(rows, threshold)
        lines.append(
            f"{threshold:9} | {s.wrongly_stopped}/{s.good} | "
            f"{s.caught}/{s.bad}"
        )
    return "\n".join(lines)


def save(rows: list[tuple[str, Path, Judged]], model: str) -> Path:
    folder = HERE / "results"
    folder.mkdir(exist_ok=True)
    now = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    target = folder / f"{now}-{model}.csv"
    with target.open("w", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(
            ["label", "file", "result", "confidence", "seconds", "error"]
        )
        for label, path, j in rows:
            writer.writerow(
                [
                    label,
                    path.name,
                    j.result,
                    j.confidence,
                    f"{j.seconds:.2f}",
                    j.error,
                ]
            )
    return target


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--photos", type=Path, default=HERE / "photos")
    parser.add_argument("--model", default="gemini-3.8-flash")
    parser.add_argument("--limit", type=int, help="정답별로 앞의 몇 장만")
    parser.add_argument(
        "--send",
        action="store_true",
        help="사진을 Gemini로 보낸다. 무료 등급은 구글이 사진을 활용한다",
    )
    parser.add_argument(
        "--pause", type=float, default=5, help="사진 사이에 쉬는 초"
    )
    args = parser.parse_args()

    photos = find_photos(args.photos)
    if args.limit:
        photos = [
            item
            for label in LABELS
            for item in [p for p in photos if p[0] == label][: args.limit]
        ]
    for label in LABELS:
        print(f"{label}: {sum(name == label for name, _ in photos)}장")
    if not photos:
        parser.exit(1, f"사진이 없습니다: {args.photos}\n")
    if not args.send:
        print("아직 보내지 않았습니다. 보내려면 --send를 붙이세요.")
        return

    client = connect()
    rows = []
    for number, (label, path) in enumerate(photos, 1):
        if rows:
            time.sleep(args.pause)
        try:
            judged = judge(client, path, args.model)
        except Stopped as reason:
            print(f"멈춤: {reason}")
            break
        rows.append((label, path, judged))
        print(
            f"[{number}/{len(photos)}] {label} -> {judged.result} "
            f"{judged.confidence:.2f} {judged.seconds:.1f}초 {judged.error}"
        )
    if not rows:
        parser.exit(1, "잰 사진이 없습니다.\n")
    print()
    print(report([(label, j) for label, _, j in rows], args.model))
    print(f"\n자세한 결과: {save(rows, args.model)}")


if __name__ == "__main__":
    main()
