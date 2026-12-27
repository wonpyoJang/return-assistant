"""판정 결과를 앱의 규칙대로 채점한다."""

from dataclasses import dataclass

from judge import Judged

ISSUES = ("tactile_paving", "crosswalk")
APP_TIMEOUT = 4.0


@dataclass
class Score:
    threshold: float
    good: int
    wrongly_stopped: int
    bad: int
    caught: int


def asks_to_move(judged: Judged, threshold: float) -> bool:
    """앱이 이용자에게 옮겨 달라고 할 판정인가."""
    return (
        judged.result in ISSUES
        and judged.confidence >= threshold
        and judged.seconds <= APP_TIMEOUT
    )


def score(rows: list[tuple[str, Judged]], threshold: float) -> Score:
    good = [j for label, j in rows if label == "ok"]
    bad = [(label, j) for label, j in rows if label in ISSUES]
    return Score(
        threshold=threshold,
        good=len(good),
        wrongly_stopped=sum(asks_to_move(j, threshold) for j in good),
        bad=len(bad),
        caught=sum(
            asks_to_move(j, threshold) and j.result == label
            for label, j in bad
        ),
    )
