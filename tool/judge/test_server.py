import importlib
import io
import json
import os
import re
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
ops_api = importlib.import_module("api.ops")

NOW = datetime(2026, 12, 27, 4, 0, tzinfo=timezone.utc)
GOOD = Check(
    vehicle=True,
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

    def get_blob(self, path, *, access):
        assert access == "private"
        return SimpleNamespace(body=self.files[path][0])

    def delete_blob(self, paths):
        for path in paths:
            del self.files[path]

    def named(self, name):
        return [b for p, (b, _) in self.files.items() if p.endswith(name)]


class ServerTest(unittest.TestCase):
    def setUp(self):
        self.blob = FakeBlob()
        secrets = {"APP_TOKEN": "app", "CRON_SECRET": "cron", "OPS_PASSWORD": "ops"}
        for patcher in (
            patch.object(shots, "blob", self.blob),
            patch.object(judge_api, "connect"),
            patch.object(judge_api, "_full_month", None),
            patch.object(judge_api, "_counted_at", None),
            patch.dict(os.environ, secrets),
        ):
            patcher.start()
            self.addCleanup(patcher.stop)

    def call(self, api, body=None, token="app", query="", **headers):
        status, _, data = self.fetch(
            api, body, query, Authorization=f"Bearer {token}", **headers
        )
        return status, json.loads(data)

    def fetch(self, api, body=None, query="", **headers):
        server = ThreadingHTTPServer(("127.0.0.1", 0), api.handler)
        threading.Thread(target=server.serve_forever, args=(0.01,)).start()
        request = urllib.request.Request(
            f"http://127.0.0.1:{server.server_port}/{query}",
            body,
            {name.replace("_", "-"): value for name, value in headers.items()},
        )
        try:
            with urllib.request.urlopen(request, timeout=10) as res:
                return res.status, res.headers, res.read()
        except urllib.error.HTTPError as error:
            with error:
                return error.code, error.headers, error.read()
        finally:
            server.shutdown()
            server.server_close()

    def shoot(self, photo=None, headers={}, **answer):
        answer = answer or {"return_value": (GOOD, 1.0, "")}
        with patch.object(judge_api, "ask", **answer) as self.ask:
            return self.call(judge_api, photo or jpeg(), **headers)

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
        saved = json.loads(self.blob.named("/answer.ok.json")[0])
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
        judge_api._counted_at = None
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
        self.assertIn(
            f"{shots.folder(shot_id)}/label.wrong.json", self.blob.files
        )

    def test_앱이_정한_번호로_저장하고_결과를_이어_적는다(self):
        mine = shots.new_id(NOW)
        _, body = self.shoot(headers={"X_Shot_Id": mine})
        self.assertEqual(body["id"], mine)
        result = json.dumps({"id": mine, "result": "skipped"}).encode()
        self.assertEqual(self.call(label_api, result)[0], 200)
        self.assertEqual(shots.load_all()[mine]["result"][0], "skipped")
        self.assertEqual(self.shoot(headers={"X_Shot_Id": "../x"})[0], 400)

    def test_이상한_번호로는_저장하지_않는다(self):
        good = shots.new_id(NOW)
        for value in (
            {"id": "../../x", "right": True},
            {"id": good + "/../x", "right": True},
            {"id": good, "right": "yes"},
            {"id": good},
            {"id": good, "result": "../x"},
            [],
        ):
            body = json.dumps(value).encode()
            self.assertEqual(self.call(label_api, body)[0], 400)
        self.assertEqual(self.blob.files, {})

    def test_장수는_10분에_한_번만_센다(self):
        with patch.object(shots, "month_is_full", return_value=False) as count:
            self.shoot()
            self.shoot()
        self.assertEqual(count.call_count, 1)

    def put_shot(self, last, **tags):
        shot_id = f"20261227T040000-{last:08x}"
        folder = shots.folder(shot_id)
        self.blob.files[f"{folder}/photo.jpg"] = (b"jpeg", NOW)
        for name, tag in tags.items():
            self.blob.files[f"{folder}/{name}.{tag}.json"] = (b"{}", NOW)
        return shot_id

    def why(self, shot_id):
        return shots.why_check(shot_id, shots.load_all()[shot_id])

    def test_사람이_볼_것만_목록에_올린다(self):
        why = lambda last, **tags: self.why(self.put_shot(last, **tags))
        self.assertEqual(why(1, answer="ok", result="passed"), [])
        self.assertEqual(why(10, answer="ok", result="passed"), ["표본"])
        self.assertEqual(
            why(2, answer="issue", result="skipped"),
            ["안내를 받고 그대로 반납"],
        )
        self.assertEqual(
            why(3, answer="ok", result="passed", label="wrong"),
            ["이용자가 틀렸다고 함"],
        )
        late = why(4, answer="ok", result="noAnswer")
        self.assertEqual(late, ["AI가 제때 답하지 못함"])
        self.assertEqual(why(5, answer="unsure"), ["AI가 확신하지 못함"])
        self.assertEqual(why(6), ["AI가 제때 답하지 못함"])

    def sign_in(self):
        _, headers, _ = self.fetch(ops_api, b'{"password": "ops"}')
        return headers["Set-Cookie"]

    def test_로그인하지_않으면_사진도_목록도_볼_수_없다(self):
        shot_id = self.put_shot(5, answer="unsure")
        review = json.dumps({"id": shot_id, "verdict": "ok"}).encode()
        old = ops_api.new_session("ops", time.time() - 9 * 3600)
        fake = ops_api.new_session("other", time.time())
        for cookie in ("", "ops=", "ops=1.x", f"ops={old}", f"ops={fake}"):
            for query, body in (
                ("?list=todo", None),
                (f"?photo={shot_id}", None),
                ("", review),
            ):
                status, _, _ = self.fetch(ops_api, body, query, Cookie=cookie)
                self.assertEqual(status, 401)
        self.assertEqual(len(self.blob.files), 2)

    def test_비밀번호가_다르거나_없으면_들이지_않는다(self):
        for body in (b'{"password": "x"}', b'{"password": 1}'):
            self.assertEqual(self.fetch(ops_api, body)[0], 401)
        with patch.dict(os.environ):
            del os.environ["OPS_PASSWORD"]
            status, _, _ = self.fetch(ops_api, b'{"password": ""}')
            self.assertEqual(status, 401)

    def test_판정하면_끝난_것으로_옮긴다(self):
        cookie = self.sign_in()
        for word in ("HttpOnly", "Secure", "SameSite=Strict"):
            self.assertIn(word, cookie)
        cookie = cookie.split(";")[0]
        shot_id = self.put_shot(5, answer="unsure")

        def items(tab):
            _, _, data = self.fetch(ops_api, None, f"?list={tab}", Cookie=cookie)
            return json.loads(data)["items"]

        self.assertEqual([item["id"] for item in items("todo")], [shot_id])
        photo = self.fetch(ops_api, None, f"?photo={shot_id}", Cookie=cookie)
        self.assertEqual((photo[0], photo[2]), (200, b"jpeg"))
        self.assertIn("private", photo[1]["Cache-Control"])
        for verdict, status in (("ok", 200), ("../x", 400)):
            body = json.dumps({"id": shot_id, "verdict": verdict}).encode()
            answer = self.fetch(ops_api, body, Cookie=cookie)
            self.assertEqual(answer[0], status)
        self.assertEqual(items("todo"), [])
        self.assertEqual(items("done")[0]["verdict"], "ok")

    def test_화면의_판정_버튼과_서버가_받는_판정이_같다(self):
        page = ops_api.PAGE.read_text()
        block = page.split("const VERDICTS = {")[1].split("}")[0]
        names = tuple(re.findall(r"(\w+):", block))
        self.assertEqual(names, shots.VERDICTS)

    def test_기기가_없는_사진은_답에_적는다(self):
        nothing = GOOD.model_copy(update={"vehicle": False, "visible": False})
        self.shoot(return_value=(nothing, 1.0, ""))
        self.assertEqual(len(self.blob.named("/answer.missing.json")), 1)

    def test_이름이_바뀌기_전에_저장한_답도_읽는다(self):
        shot_id = self.put_shot(10)
        path = f"{shots.folder(shot_id)}/answer.json"
        self.blob.files[path] = (b"{}", NOW)
        self.assertEqual(self.why(shot_id), ["표본"])

    def test_30일이_지난_것만_지운다(self):
        self.blob.files = {
            "shots/a": (b"", NOW - timedelta(days=30, seconds=1)),
            "shots/b": (b"", NOW - timedelta(days=30)),
        }
        self.assertEqual(shots.delete_old(NOW), 1)
        self.assertEqual(list(self.blob.files), ["shots/b"])


if __name__ == "__main__":
    unittest.main()
