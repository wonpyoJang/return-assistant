"""앱이 부르는 판정 API의 문서를 코드에서 만든다.

python openapi.py를 돌리면 docs/api/openapi.json을 새로 쓴다.
"""

import json
from pathlib import Path

from pydantic import BaseModel, Field
from pydantic.json_schema import models_json_schema

from check import Check, Seen
from verdict import Judged

FILE = Path(__file__).parents[2] / "docs/api/openapi.json"
REF = "#/components/schemas/{model}"


class JudgeReply(BaseModel):
    check: Check | None = Field(description="AI가 답하지 못했으면 null.")
    seconds: float = Field(description="AI가 답하는 데 걸린 초.")
    error: str = Field(description="실패한 까닭. 없으면 빈 글자.")
    id: str | None = Field(description="사진 번호. 저장하지 못했으면 null.")


class ShotRecord(BaseModel):
    """저장만 하고 앱에는 보내지 않는 기록. 이 버전을 배포하기 전의 기록에는
    seen, judged, prompt가 없다."""

    check: Check | None
    seconds: float
    error: str
    seen: Seen | None = Field(description="AI가 답한 그대로.")
    judged: Judged | None = Field(description="check에서 규칙으로 정한 판정.")
    model: str
    prompt: str = Field(description="질문, 스키마, 모델, 설정을 묶은 번호.")
    taken_at: str = Field(description="받은 시각. UTC.")


class Error(BaseModel):
    error: str


def _reply(text: str, model: type[BaseModel]) -> dict:
    schema = {"$ref": REF.format(model=model.__name__)}
    return {
        "description": text,
        "content": {"application/json": {"schema": schema}},
    }


def _header(name: str, text: str) -> dict:
    return {
        "name": name,
        "in": "header",
        "required": False,
        "description": text,
        "schema": {"type": "string"},
    }


def document() -> dict:
    models = (JudgeReply, ShotRecord, Error)
    _, found = models_json_schema(
        [(model, "serialization") for model in models], ref_template=REF
    )
    judge = {
        "operationId": "judgeParking",
        "summary": "반납 사진 한 장의 주차 상태를 묻는다",
        "description": "앱은 4초까지 기다린다. 답이 없어도 반납은 끝난다.",
        "security": [{"appToken": []}],
        "parameters": [
            _header("X-Shot-Id", "앱이 정한 사진 번호. 없으면 서버가 정한다."),
            _header("X-Return-Id", "같은 반납의 사진을 묶는 번호."),
        ],
        "requestBody": {
            "required": True,
            "description": "4MB 이하의 사진.",
            "content": {
                "image/jpeg": {"schema": {"type": "string", "format": "binary"}}
            },
        },
        "responses": {
            "200": _reply("답. check가 null이면 판정하지 못했다.", JudgeReply),
            "400": _reply("사진이나 사진 번호를 읽지 못했다.", Error),
            "401": _reply("토큰이 없거나 다르다.", Error),
            "413": _reply("내용이 없거나 너무 크다.", Error),
            "429": _reply("이번 달 장수를 다 썼다.", Error),
            "502": _reply("Gemini가 거절했다.", JudgeReply),
        },
    }
    return {
        "openapi": "3.1.0",
        "info": {
            "title": "AI 반납 도우미 판정 API",
            "version": "1.0.0",
            "description": "개인 과제이며 더스윙의 공식 API가 아니다.",
        },
        "servers": [{"url": "https://return-judge.vercel.app"}],
        "paths": {"/api/judge": {"post": judge}},
        "components": {
            "schemas": found["$defs"],
            "securitySchemes": {
                "appToken": {"type": "http", "scheme": "bearer"}
            },
        },
    }


def text() -> str:
    return json.dumps(document(), ensure_ascii=False, indent=2) + "\n"


if __name__ == "__main__":
    FILE.write_text(text())
