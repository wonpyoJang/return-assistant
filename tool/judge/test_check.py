import base64
import json
import os
import unittest
from unittest.mock import patch

import check
from judge import Stopped, connect
from test_issues import FINE
from test_judge import FakeGemini

GOOD = json.dumps(FINE)
PHOTO = base64.b64encode(b"jpeg").decode()


@patch.object(check, "RETRY_WAIT", 0)
class AskTest(unittest.TestCase):
    def ask(self, *codes):
        self.failures = []
        with (
            patch.dict(os.environ, {"GEMINI_API_KEY": "test"}),
            FakeGemini(GOOD, codes=codes) as gemini,
        ):
            self.requests = gemini.requests
            return check.ask(
                connect(gemini.url), PHOTO, on_failure=self.failures.append
            )

    def test_금방_실패하면_한_번_더_묻는다(self):
        answer, _, error = self.ask(503, 200)
        self.assertEqual((answer.where, error), ("보도", ""))
        self.assertEqual(len(self.requests), 2)

    def test_두_번_실패하면_더_묻지_않는다(self):
        answer, _, error = self.ask(500, 503, 200)
        self.assertEqual((answer, error), (None, "InternalServerError"))
        self.assertEqual(len(self.requests), 2)

    def test_늦게_실패하면_다시_묻지_않는다(self):
        with patch.object(check, "RETRY_WITHIN", 0):
            answer, _, _ = self.ask(503, 200)
        self.assertIsNone(answer)
        self.assertEqual(len(self.requests), 1)

    def test_키와_무료_한도_문제는_다시_묻지_않는다(self):
        for code in (401, 429):
            with self.subTest(code), self.assertRaises(Stopped):
                self.ask(code, 200)
            self.assertEqual(len(self.requests), 1)

    def test_성공해도_앞선_실패의_번호와_까닭을_남긴다(self):
        self.ask(503, 200)
        [failure] = self.failures
        self.assertEqual(failure["status"], 503)
        self.assertIn("x", failure["message"])
        self.assertGreaterEqual(failure["seconds"], 0)


if __name__ == "__main__":
    unittest.main()
