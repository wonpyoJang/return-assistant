import importlib
import io
import json
import os
import threading
import time
import unittest
import urllib.error
import urllib.request
from datetime import datetime, timedelta, timezone
from http.server import ThreadingHTTPServer
from types import SimpleNamespace
from unittest.mock import patch

from PIL import Image

import shots
from check import Check
from judge import Stopped

judge_api = importlib.import_module("api.judge")
label_api = importlib.import_module("api.label")
cleanup_api = importlib.import_module("api.cleanup")

NOW = datetime(2026, 12, 27, 4, 0, tzinfo=timezone.utc)
GOOD = Check(
    where="보도",
    visible=True,
    on_tactile=False,
    blocks_crosswalk=False,
    fallen=False,
    on_road=False,
)


def jpeg(location: bool = False) -> bytes:
    out = io.BytesIO()
    exif = Image.Exif()
    if location:
        exif.get_ifd(0x8825)[1] = "N"
    Image.new("RGB", (40, 30)).save(out, "JPEG", exif=exif)
    return out.getvalue()


class FakeBlob:
    def __init__(self):
        self.files = {}
        self.broken = None

    def put_blob(self, path, body, *, access, **_):
        assert access == "private"
        if self.broken:
            self.broken()
        self.files[path] = (body, NOW)

    def query_blobs(self, *, prefix):
        if self.broken:
            self.broken()
        for path, (_, at) in list(self.files.items()):
            if path.startswith(prefix):
                yield SimpleNamespace(pathname=path, uploaded_at=at)

    def delete_blob(self, paths):
        for path in paths:
            del self.files[path]

    def named(self, name):
        return [b for p, (b, _) in self.files.items() if p.endswith(name)]


class ServerTest(unittest.TestCase):
    def setUp(self):
        self.blob = FakeBlob()
        secrets = {"APP_TOKEN": "app", "CRON_SECRET": "cron"}
        for patcher in (
            patch.object(shots, "blob", self.blob),
            patch.object(judge_api, "connect"),
            patch.object(judge_api, "_full_month", None),
            patch.dict(os.environ, secrets),
        ):
            patcher.start()
            self.addCleanup(patcher.stop)

    def call(self, api, body=None, token="app"):
        server = ThreadingHTTPServer(("127.0.0.1", 0), api.handler)
        threading.Thread(target=server.serve_forever).start()
        request = urllib.request.Request(
            f"http://127.0.0.1:{server.server_port}/",
            body,
            {"Authorization": f"Bearer {token}"},
        )
        try:
            with urllib.request.urlopen(request, timeout=10) as res:
                return res.status, json.loads(res.read())
        except urllib.error.HTTPError as error:
            with error:
                return error.code, json.loads(error.read())
        finally:
            server.shutdown()
            server.server_close()

    def shoot(self, photo=None, **answer):
        answer = answer or {"return_value": (GOOD, 1.0, "")}
        with patch.object(judge_api, "ask", **answer) as self.ask:
            return self.call(judge_api, photo or jpeg())

    def test_비밀_글자가_없으면_아무것도_하지_않는다(self):
        for api in (judge_api, label_api, cleanup_api):
            body = None if api is cleanup_api else b"{}"
            self.assertEqual(self.call(api, body, token="x")[0], 401)
        self.assertEqual(self.call(cleanup_api, token="app")[0], 401)

    def test_비밀_글자를_설정하지_않으면_열리지_않는다(self):
        with patch.dict(os.environ):
            del os.environ["APP_TOKEN"]
            self.assertEqual(self.call(judge_api, token="")[0], 401)
            self.assertEqual(self.call(judge_api, token="None")[0], 401)

    def test_사진과_답을_비공개로_저장한다(self):
        status, body = self.shoot()
        self.assertEqual((status, body["check"]["where"]), (200, "보도"))
        self.assertTrue(shots.is_id(body["id"]))
        self.assertEqual(len(self.blob.named("/photo.jpg")), 1)
        saved = json.loads(self.blob.named("/answer.json")[0])
        self.assertEqual(saved["check"], body["check"])
        self.assertIn("model", saved)

    def test_위치_정보는_저장하지_않는다(self):
        photo = jpeg(location=True)
        self.assertTrue(Image.open(io.BytesIO(photo)).getexif().get_ifd(0x8825))
        self.shoot(photo)
        saved = Image.open(io.BytesIO(self.blob.named("/photo.jpg")[0]))
        self.assertFalse(dict(saved.getexif()))

    def test_저장소가_고장_나도_답은_보낸다(self):
        self.blob.broken = lambda: 1 / 0
        status, body = self.shoot()
        self.assertEqual((status, body["id"]), (200, None))
        self.assertEqual(body["check"]["where"], "보도")

    def test_저장소가_느려도_답을_오래_붙들지_않는다(self):
        self.blob.broken = lambda: time.sleep(1)
        started = time.monotonic()
        with patch.object(judge_api, "STORE_SECONDS", 0.1):
            status, body = self.shoot()
        self.assertEqual((status, body["id"]), (200, None))
        self.assertLess(time.monotonic() - started, 0.9)

    def test_이번_달_장수를_다_쓰면_묻지_않는다(self):
        self.shoot()
        with patch.object(shots, "MONTHLY_LIMIT", 1):
            self.assertEqual(self.shoot()[0], 200)
            self.assertEqual(self.shoot()[0], 429)
        self.ask.assert_not_called()
        self.assertEqual(len(self.blob.named("/photo.jpg")), 2)

    def test_사진이_아니거나_너무_크면_묻지_않는다(self):
        self.assertEqual(self.shoot(b"hello")[0], 400)
        self.ask.assert_not_called()
        with patch.object(judge_api, "MAX_BYTES", 10):
            self.assertEqual(self.shoot()[0], 413)

    def test_거절된_까닭을_앱에_보이지_않는다(self):
        status, body = self.shoot(side_effect=Stopped("key=abc"))
        self.assertEqual(status, 502)
        self.assertNotIn("abc", json.dumps(body))

    def test_의견을_사진_옆에_저장한다(self):
        shot_id = self.shoot()[1]["id"]
        body = json.dumps({"id": shot_id, "right": False}).encode()
        self.assertEqual(self.call(label_api, body)[0], 200)
        path = f"{shots.folder(shot_id)}/label.json"
        self.assertFalse(json.loads(self.blob.files[path][0])["right"])

    def test_이상한_번호로는_저장하지_않는다(self):
        good = shots.new_id(NOW)
        for value in (
            {"id": "../../x", "right": True},
            {"id": good + "/../x", "right": True},
            {"id": good, "right": "yes"},
            {"id": good},
            [],
        ):
            body = json.dumps(value).encode()
            self.assertEqual(self.call(label_api, body)[0], 400)
        self.assertEqual(self.blob.files, {})

    def test_30일이_지난_것만_지운다(self):
        self.blob.files = {
            "shots/a": (b"", NOW - timedelta(days=30, seconds=1)),
            "shots/b": (b"", NOW - timedelta(days=30)),
        }
        self.assertEqual(shots.delete_old(NOW), 1)
        self.assertEqual(list(self.blob.files), ["shots/b"])


if __name__ == "__main__":
    unittest.main()
