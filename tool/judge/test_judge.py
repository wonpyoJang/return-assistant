import base64
import io
import json
import tempfile
import threading
import unittest
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

import anthropic
from PIL import Image

from evaluate import find_photos, report
from judge import LONG_EDGE, Judged, judge, prepare
from score import score


class FakeClaude:
    """이 컴퓨터 안에서만 도는 가짜 API. 받은 요청을 기억한다."""

    def __init__(self, text="", stop_reason="end_turn", status=200):
        fake = self
        self.requests = []

        class Handler(BaseHTTPRequestHandler):
            def do_POST(self):
                size = int(self.headers["content-length"])
                fake.requests.append(json.loads(self.rfile.read(size)))
                body = {
                    "id": "msg_test",
                    "type": "message",
                    "role": "assistant",
                    "model": "claude-opus-5-6",
                    "content": [{"type": "text", "text": text}],
                    "stop_reason": stop_reason,
                    "stop_sequence": None,
                    "usage": {"input_tokens": 1000, "output_tokens": 50},
                }
                if status != 200:
                    body = {
                        "type": "error",
                        "error": {"type": "api_error", "message": "x"},
                    }
                self.send_response(status)
                self.send_header("content-type", "application/json")
                self.end_headers()
                self.wfile.write(json.dumps(body).encode())

            def log_message(self, *args):
                pass

        self.server = HTTPServer(("127.0.0.1", 0), Handler)
        threading.Thread(target=self.server.serve_forever).start()
        self.client = anthropic.Anthropic(
            api_key="test",
            base_url=f"http://127.0.0.1:{self.server.server_port}",
            max_retries=0,
        )

    def __enter__(self):
        return self

    def __exit__(self, *args):
        self.client.close()
        self.server.shutdown()
        self.server.server_close()


class JudgeTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        (self.root / "ok").mkdir()
        self.photo = self.root / "ok" / "bike.jpg"
        exif = Image.Exif()
        exif[0x010E] = "PRIVATE-NOTE"
        exif.get_ifd(0x8825)[1] = "N"
        Image.new("RGB", (4000, 3000), "gray").save(self.photo, exif=exif)

    def ask(self, **fake):
        with FakeClaude(**fake) as claude:
            judged = judge(claude.client, self.photo, "claude-opus-5-6")
        return judged, claude.requests

    def test_위치와_메모를_지우고_줄여서_보낸다(self):
        self.assertIn(b"PRIVATE-NOTE", self.photo.read_bytes())
        sent = base64.b64decode(prepare(self.photo))
        self.assertNotIn(b"PRIVATE-NOTE", sent)
        with Image.open(io.BytesIO(sent)) as image:
            self.assertEqual(max(image.size), LONG_EDGE)
            self.assertFalse(dict(image.getexif()))

    def test_판정을_읽는다(self):
        text = '{"result": "tactile_paving", "confidence": 0.93}'
        judged, requests = self.ask(text=text)
        self.assertEqual(judged.result, "tactile_paving")
        self.assertEqual(judged.confidence, 0.93)
        config = requests[0]["output_config"]
        self.assertEqual(config["effort"], "low")
        self.assertEqual(config["format"]["type"], "json_schema")

    def test_거절_고장_잘린_답은_답_없음이다(self):
        for fake in (
            {"text": "", "stop_reason": "refusal"},
            {"status": 500},
            {"text": '{"result": "o', "stop_reason": "max_tokens"},
        ):
            with self.subTest(fake):
                judged, _ = self.ask(**fake)
                self.assertEqual(judged.result, "no_answer")
                self.assertTrue(judged.error)

    def test_로그인_문제는_바로_멈춘다(self):
        with self.assertRaises(anthropic.AuthenticationError):
            self.ask(status=401)

    def test_폴더_이름을_정답으로_쓴다(self):
        (self.root / "ok" / "메모.txt").write_text("x")
        self.assertEqual(find_photos(self.root), [("ok", self.photo)])


class ScoreTest(unittest.TestCase):
    def test_확신이_모자라거나_늦으면_막지_않는다(self):
        rows = [
            ("ok", Judged("tactile_paving", 0.95, 1)),
            ("ok", Judged("tactile_paving", 0.6, 1)),
            ("ok", Judged("crosswalk", 0.99, 5)),
            ("crosswalk", Judged("crosswalk", 0.9, 1)),
            ("crosswalk", Judged("tactile_paving", 0.9, 1)),
            ("tactile_paving", Judged("no_answer", 0, 1)),
        ]
        strict = score(rows, 0.9)
        self.assertEqual((strict.wrongly_stopped, strict.good), (1, 3))
        self.assertEqual((strict.caught, strict.bad), (1, 3))
        self.assertEqual(score(rows, 0.5).wrongly_stopped, 2)

    def test_비용을_계산한다(self):
        rows = [("ok", Judged("ok", 0.9, 1, 1000, 50))]
        self.assertIn("$0.0050", report(rows, "claude-opus-5-6"))


if __name__ == "__main__":
    unittest.main()
