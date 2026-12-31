import base64
import io
import json
import os
import tempfile
import threading
import unittest
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from unittest.mock import patch

from PIL import Image

from evaluate import find_photos, report
from judge import LONG_EDGE, Judged, Stopped, connect, judge, prepare
from score import score


class FakeGemini:
    """이 컴퓨터 안에서만 도는 가짜 API. 받은 요청을 기억한다."""

    def __init__(self, text="", status="completed", code=200, codes=()):
        """codes를 주면 요청마다 차례로 그 상태 번호로 답한다."""
        fake = self
        self.requests = []
        body = {
            "id": "test",
            "object": "interaction",
            "status": status,
            "model": "gemini-3.8-flash",
            "created": "2026-12-27T00:00:00Z",
            "updated": "2026-12-27T00:00:00Z",
            "steps": [
                {
                    "type": "model_output",
                    "content": [{"type": "text", "text": text}],
                }
            ],
            "usage": {
                "total_input_tokens": 1000,
                "total_output_tokens": 50,
                "total_thought_tokens": 150,
                "total_tokens": 1200,
            },
        }
        codes = codes or (code,)

        class Handler(BaseHTTPRequestHandler):
            def do_POST(self):
                size = int(self.headers["content-length"])
                turn = min(len(fake.requests), len(codes) - 1)
                fake.requests.append(json.loads(self.rfile.read(size)))
                code, reply = codes[turn], body
                if code != 200:
                    reply = {"error": {"code": code, "message": "x"}}
                self.send_response(code)
                self.send_header("content-type", "application/json")
                self.end_headers()
                self.wfile.write(json.dumps(reply).encode())

            def log_message(self, *args):
                pass

        self.server = HTTPServer(("127.0.0.1", 0), Handler)
        threading.Thread(target=self.server.serve_forever).start()
        self.url = f"http://127.0.0.1:{self.server.server_port}"

    def __enter__(self):
        return self

    def __exit__(self, *args):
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
        with (
            patch.dict(os.environ, {"GEMINI_API_KEY": "test"}),
            FakeGemini(**fake) as gemini,
        ):
            client = connect(gemini.url)
            judged = judge(client, self.photo, "gemini-3.8-flash")
        return judged, gemini.requests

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
        self.assertEqual(judged.output_tokens, 200)
        self.assertEqual(len(requests), 1)

    def test_구글_서버에_저장하지_않게_한다(self):
        _, requests = self.ask(text='{"result": "ok", "confidence": 1}')
        self.assertIs(requests[0]["store"], False)

    def test_고장과_잘린_답은_답_없음이다(self):
        for fake in (
            {"text": ""},
            {"code": 500},
            {"status": "failed"},
            {"text": '{"result": "o', "status": "incomplete"},
        ):
            with self.subTest(fake):
                judged, _ = self.ask(**fake)
                self.assertEqual(judged.result, "no_answer")
                self.assertTrue(judged.error)

    def test_키와_무료_한도_문제는_바로_멈춘다(self):
        for code in (401, 404, 429):
            with self.subTest(code), self.assertRaises(Stopped):
                self.ask(code=code)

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
        self.assertIn("$0.0019", report(rows, "gemini-3.8-flash"))


if __name__ == "__main__":
    unittest.main()
