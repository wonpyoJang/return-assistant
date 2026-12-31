"""AI가 알아보는 주차 문제의 목록을 issues.json에서 읽는다.

목록에서 앞에 적은 문제를 이용자에게 먼저 알린다.
"""

import json
from pathlib import Path
from typing import Literal

from pydantic import BaseModel, ConfigDict, TypeAdapter, model_validator


class Issue(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    # 저장 파일 이름과 앱이 쓴다. 이미 저장한 자료가 있어 바꾸지 않는다.
    code: str
    # AI의 답(check.py의 Check)에 따로 칸이 있는 처음 네 문제의 칸 이름.
    field: str | None = None
    # 나머지 문제에서 AI에게 묻는 말. AI는 Check의 also에 code를 적는다.
    ask: str | None = None
    # 이용자가 할 일: place는 옮기기, posture는 세우기.
    family: Literal["place", "posture"]
    # watch는 기록만 하고, advise는 이용자에게 알린다.
    stage: Literal["watch", "advise"]
    name: str
    how: str
    # 현장에서 조치할 기한(시간). 가정이다.
    fixHours: int

    @model_validator(mode="after")
    def asked_one_way(self):
        if (self.field is None) == (self.ask is None):
            raise ValueError(f"{self.code}: field와 ask 중 하나만 적는다")
        return self

    def is_in(self, check: dict) -> bool:
        if self.field:
            return check[self.field]
        # also가 생기기 전에 저장한 답에는 이 칸이 없다.
        return self.code in check.get("also", ())


ALL = TypeAdapter(tuple[Issue, ...]).validate_json(
    Path(__file__).with_name("issues.json").read_bytes()
)
# 이용자에게 알리는 문제. 사람이 판정하고 AI 시험을 채점할 때도 이것만 쓴다.
CODES = tuple(issue.code for issue in ALL if issue.stage == "advise")
ALSO = {issue.code: issue.ask for issue in ALL if issue.ask}


def seen(check: dict) -> list[Issue]:
    """사진에 보인 문제. 기기나 바닥이 보이는지는 호출하는 쪽이 먼저 본다."""
    return [issue for issue in ALL if issue.is_in(check)]


def told(check: dict) -> list[Issue]:
    """보인 문제 가운데 이용자에게 알리는 것."""
    return [issue for issue in seen(check) if issue.stage == "advise"]


def reply(check: dict | None) -> dict:
    """앱에 보내는 답. 모양은 README의 「앱에 보내는 답」에 적었다.

    photo가 None이면 판정하지 못한 것이다. issues가 비었다고 잘 세운 것으로
    읽으면 안 된다.
    """
    photo, where, found = None, None, []
    if check and not check["vehicle"]:
        # 기기가 없다는 것은 확실한 답이라 사진은 clear다.
        photo = "clear"
        found = [{"code": "missing", "family": "photo", "stage": "advise"}]
    elif check and not check["visible"]:
        photo = "unclear"
    elif check:
        photo, where = "clear", check["where"]
        found = [
            issue.model_dump(include={"code", "family", "stage"})
            for issue in seen(check)
        ]
    return {"version": 2, "photo": photo, "where": where, "issues": found}


def fill(page: str) -> str:
    """화면의 ISSUE_LIST 자리에 목록을 넣는다."""
    found = json.dumps([i.model_dump() for i in ALL], ensure_ascii=False)
    return page.replace("ISSUE_LIST", found.replace("<", "\\u003c"))
