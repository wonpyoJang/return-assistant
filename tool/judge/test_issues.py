import unittest
from unittest.mock import patch

import issues
import shots
import testset

FINE = {
    "vehicle": True,
    "device": "bicycle",
    "where": "보도",
    "visible": True,
    "on_tactile": False,
    "blocks_crosswalk": False,
    "fallen": False,
    "on_road": False,
}


def codes(reply: dict) -> list[str]:
    return [issue["code"] for issue in reply["issues"]]


class IssuesTest(unittest.TestCase):
    def test_보인_문제를_알리는_순서대로_보낸다(self):
        reply = issues.reply({**FINE, "fallen": True, "on_tactile": True})
        self.assertEqual(reply["version"], 2)
        self.assertEqual((reply["photo"], reply["where"]), ("clear", "보도"))
        self.assertEqual(
            reply["issues"],
            [
                {"code": "tactile", "family": "place", "stage": "advise"},
                {"code": "fallen", "family": "posture", "stage": "advise"},
            ],
        )

    def test_문제가_없으면_목록이_비어_있다(self):
        reply = issues.reply(FINE)
        self.assertEqual((reply["photo"], reply["issues"]), ("clear", []))

    def test_판정하지_못한_답은_잘_세운_답과_다르다(self):
        self.assertIsNone(issues.reply(None)["photo"])
        dark = {**FINE, "visible": False, "on_tactile": True}
        reply = issues.reply(dark)
        self.assertEqual((reply["photo"], reply["issues"]), ("unclear", []))

    def test_기기가_없으면_다시_찍을_문제로_보낸다(self):
        nothing = {**FINE, "vehicle": False, "visible": False}
        reply = issues.reply(nothing)
        self.assertEqual((reply["photo"], reply["where"]), ("clear", None))
        self.assertEqual(codes(reply), ["missing"])
        self.assertEqual(reply["issues"][0]["family"], "photo")

    def test_기록만_하는_문제는_알릴_것으로_세지_않는다(self):
        first, *rest = issues.ALL
        watched = first.model_copy(update={"stage": "watch"})
        check = {**FINE, first.field: True}
        with patch.object(issues, "ALL", (watched, *rest)):
            self.assertEqual(codes(issues.reply(check)), [first.code])
            self.assertEqual(issues.reply(check)["issues"][0]["stage"], "watch")
            self.assertEqual(shots.answer_kind(check), "ok")
            self.assertEqual(testset.found(check), "ok")
            both = {**check, "fallen": True}
            self.assertEqual(testset.found(both), "fallen")


if __name__ == "__main__":
    unittest.main()
