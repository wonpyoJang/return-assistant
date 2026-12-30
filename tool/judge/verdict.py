"""본 사실에서 AI 판정을 정한다. 판정의 규칙은 여기에만 둔다.

AI에게 통과인지 묻지 않아 같은 사실이면 언제나 같은 판정이 나온다. 저장된
check만 있으면 규칙을 바꾼 뒤 옛 사진의 판정도 다시 셀 수 있다. fail은
사진에 문제가 보인다는 뜻이다. 이용자를 막을지는 앱의 ReturnPolicy가 정한다.
"""

from enum import StrEnum

from pydantic import BaseModel, Field

# 앱이 문제를 알리는 순서와 같다.
ISSUES = {
    "on_tactile": "tactile",
    "blocks_crosswalk": "crosswalk",
    "on_road": "road",
    "fallen": "fallen",
}


class Result(StrEnum):
    PASS = "pass"
    FAIL = "fail"
    UNSURE = "unsure"


class Reason(StrEnum):
    MISSING = "missing"
    TACTILE = "tactile"
    CROSSWALK = "crosswalk"
    ROAD = "road"
    FALLEN = "fallen"


class Judged(BaseModel):
    result: Result
    reasons: list[Reason] = Field(
        description="fail일 때만 있다. 먼저 알릴 것이 앞에 온다."
    )
    direction: str | None = Field(
        default=None,
        description="무엇을 하면 되는지 AI가 적은 지시 한 문장. 할 일이 없거나"
        " AI가 적지 않았으면 null. 기록만 하고 이용자에게 보이지 않는다.",
    )


def decide_result(check: dict, direction: str = "") -> Judged:
    if not check["vehicle"]:
        result, reasons = Result.FAIL, [Reason.MISSING]
    elif not check["visible"]:
        result, reasons = Result.UNSURE, []
    else:
        reasons = [Reason(name) for key, name in ISSUES.items() if check[key]]
        result = Result.FAIL if reasons else Result.PASS
    # 통과한 사진에 할 일이 적혀 있으면 판정과 어긋나므로 버린다.
    todo = direction.strip() if result != Result.PASS else ""
    return Judged(result=result, reasons=reasons, direction=todo or None)
