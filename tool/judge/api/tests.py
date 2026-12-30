"""시스템 관리자가 정답을 아는 사진들로 AI를 시험한다.

Gemini 무료 한도가 1분에 15번이라 한꺼번에 돌릴 수 없다. 화면이 한 장씩
천천히 부르고, 다 끝나면 답을 모아 보낸다.
"""

import io
from urllib.parse import parse_qs, urlsplit

import staff
import testset
from check import MODEL, ask, to_check
from judge import Stopped, connect, prepare

_client = None


def _answers(sent, names: set[str]) -> dict[str, dict]:
    """화면이 보낸 답에서 아는 값만 골라 담는다."""
    if not isinstance(sent, dict) or not sent or not sent.keys() <= names:
        raise staff.Refused("시험 결과를 읽지 못했습니다")
    answers = {}
    for name, answer in sent.items():
        match answer:
            case {"found": found, "seconds": int() | float() as seconds} if (
                found in testset.FOUND and 0 <= seconds < 100
            ):
                answers[name] = {"found": found, "seconds": seconds}
            case _:
                raise staff.Refused("시험 결과를 읽지 못했습니다")
    return answers


class handler(staff.StaffHandler):
    def do_GET(self):
        self.safely(self._get)

    def _get(self) -> None:
        if not self.need("tests"):
            return
        name = parse_qs(urlsplit(self.path).query).get("photo", [""])[0]
        if not name:
            value = {"items": testset.items(), "runs": testset.last_runs()}
            return self.reply(200, value)
        if not testset.NAME.fullmatch(name):
            return self.reply(404, {"error": "없는 사진"})
        jpeg = testset.photo(name)
        self.send(200, jpeg, "image/jpeg", "private, max-age=3600")

    def do_POST(self):
        body = self.json_body(limit=50_000)
        if body is not None:
            self.safely(lambda: self._post(body))

    def _post(self, body: dict) -> None:
        if not self.need("tests"):
            return
        if "answers" in body:
            names = {item["name"] for item in testset.items()}
            answers = _answers(body["answers"], names)
            run = testset.save_run(self.username, MODEL, answers)
            return self.reply(200, run)
        self._try_one(body.get("name"))

    def _try_one(self, name) -> None:
        global _client
        if not isinstance(name, str) or not testset.NAME.fullmatch(name):
            raise staff.Refused("없는 사진입니다")
        data = prepare(io.BytesIO(testset.photo(name)))
        _client = _client or connect()
        try:
            seen, seconds, error = ask(_client, data)
        except Stopped as reason:
            print(f"시험 멈춤: {reason}", flush=True)
            text = "Gemini가 거절했습니다. 한도를 다 썼을 수 있습니다"
            return self.reply(429, {"error": text})
        check = seen and to_check(seen).model_dump()
        value = {
            "found": testset.found(check),
            "where": check["where"] if check else "",
            "seconds": round(seconds, 1),
            "error": error,
        }
        self.reply(200, value)
