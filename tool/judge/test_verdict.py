import json
import re
import unittest

import openapi
import shots
import testset
from check import SCHEMA, Seen, to_check
from test_server import GOOD, ServerCase, on
from verdict import ISSUES, Reason, decide_result

SAY = "오른쪽 빈 보도로 옮겨 주세요."


def judged(**facts):
    seen = on(**facts)
    answer = decide_result(to_check(seen).model_dump(), seen.direction)
    return answer.result, [str(reason) for reason in answer.reasons]


class VerdictTest(ServerCase):
    def test_본_것에서_판정과_까닭을_정한다(self):
        for facts, expected in (
            ({}, ("pass", [])),
            ({"posture": "leaning"}, ("pass", [])),
            ({"under": ["other"]}, ("pass", [])),
            ({"under": ["road", "sidewalk"]}, ("pass", [])),
            ({"under": ["road"]}, ("fail", ["road"])),
            ({"under": ["sidewalk", "tactile"]}, ("fail", ["tactile"])),
            ({"under": ["crosswalk"]}, ("fail", ["crosswalk"])),
            ({"crosswalk": "blocked"}, ("fail", ["crosswalk"])),
            ({"posture": "fallen"}, ("fail", ["fallen"])),
            (
                {"posture": "fallen", "under": ["road", "tactile"]},
                ("fail", ["tactile", "road", "fallen"]),
            ),
            (
                {"under": ["tactile"], "posture": "unknown"},
                ("fail", ["tactile"]),
            ),
            ({"device": "none"}, ("fail", ["missing"])),
            ({"device": "other", "under": ["road"]}, ("unsure", [])),
            ({"under": ["unknown"]}, ("unsure", [])),
            ({"under": []}, ("unsure", [])),
            ({"under": [], "crosswalk": "blocked"}, ("unsure", [])),
            ({"posture": "unknown"}, ("unsure", [])),
        ):
            with self.subTest(facts=facts):
                self.assertEqual(judged(**facts), expected)

    def test_지시는_할_일이_있을_때만_남긴다(self):
        for facts, expected in (
            ({}, None),
            ({"under": ["tactile"]}, SAY),
            ({"under": ["unknown"]}, SAY),
            ({"under": ["tactile"], "direction": " "}, None),
        ):
            seen = on(**{"direction": SAY} | facts)
            answer = decide_result(to_check(seen).model_dump(), seen.direction)
            self.assertEqual(answer.direction, expected, facts)

    def test_지시를_빠뜨려도_나머지_답은_쓴다(self):
        self.assertIn("direction", SCHEMA["required"])
        answer = GOOD.model_dump(exclude={"direction"})
        self.assertEqual(Seen(**answer).direction, "")

    def test_AI에게_보내는_모양에는_참조가_없다(self):
        self.assertNotRegex(json.dumps(SCHEMA), r"\$ref|\$defs")

    def test_관리_화면과_시험이_같은_판정을_쓴다(self):
        self.assertEqual({*Reason}, {"missing", *ISSUES.values()})
        for facts, kind, found in (
            ({}, "ok", "ok"),
            ({"under": ["road"]}, "issue", "road"),
            ({"device": "none"}, "missing", "missing"),
            ({"under": []}, "unsure", "unsure"),
        ):
            check = to_check(on(**facts)).model_dump()
            self.assertEqual(shots.answer_kind(check), kind)
            self.assertEqual(testset.found(check), found)

    def test_판정은_저장만_하고_앱에는_보내지_않는다(self):
        seen = on(under=["tactile"], direction=SAY)
        _, reply = self.shoot(return_value=(seen, 1.0, ""))
        self.assertEqual({*reply}, {*openapi.JudgeReply.model_fields})
        record = json.loads(self.blob.named(".json")[0])
        self.assertEqual({*record}, {*openapi.ShotRecord.model_fields})
        openapi.ShotRecord.model_validate(record)
        self.assertEqual(
            record["judged"],
            {"result": "fail", "reasons": ["tactile"], "direction": SAY},
        )

    def test_답이_없어도_같은_모양으로_남긴다(self):
        self.shoot(return_value=(None, 9.0, "Down"))
        record = json.loads(self.blob.named(".json")[0])
        self.assertEqual((record["seen"], record["judged"]), (None, None))
        openapi.ShotRecord.model_validate(record)

    def test_API_문서가_코드와_같다(self):
        text = openapi.FILE.read_text()
        self.assertEqual(text, openapi.text(), "python openapi.py를 돌리세요")
        named = set(re.findall(r"#/components/schemas/(\w+)", text))
        schemas = json.loads(text)["components"]["schemas"]
        self.assertLessEqual(named, {*schemas})


if __name__ == "__main__":
    unittest.main()
