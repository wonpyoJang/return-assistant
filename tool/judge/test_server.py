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
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone
from http.server import ThreadingHTTPServer
from types import SimpleNamespace
from unittest.mock import patch

from PIL import Image
from vercel.blob import BlobNotFoundError

import issues
import shots
import staff
import testset
from check import Check
from judge import Stopped

judge_api = importlib.import_module("api.judge")
label_api = importlib.import_module("api.label")
cleanup_api = importlib.import_module("api.cleanup")
ops_api = importlib.import_module("api.ops")
accounts_api = importlib.import_module("api.accounts")
tests_api = importlib.import_module("api.tests")
notice_api = importlib.import_module("api.notice")

NOW = datetime(2026, 12, 27, 4, 0, tzinfo=timezone.utc)
GOOD = Check(
    vehicle=True,
    device="bicycle",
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

    def put_blob(self, path, body, *, access, allow_overwrite=False, **_):
        assert access == "private"
        if self.broken:
            self.broken()
        if path in self.files and not allow_overwrite:
            raise RuntimeError("already exists")
        # 다시 저장하면 가장 새 파일이 된다.
        self.files.pop(path, None)
        self.files[path] = (body, NOW)

    def head_blob(self, path):
        if path not in self.files:
            raise BlobNotFoundError()
        return SimpleNamespace(pathname=path)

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


class ServerCase(unittest.TestCase):
    def setUp(self):
        self.blob = FakeBlob()
        secrets = {"APP_TOKEN": "app", "CRON_SECRET": "cron", "OPS_PASSWORD": "ops"}
        for patcher in (
            patch.object(shots, "blob", self.blob),
            patch.object(staff, "blob", self.blob),
            patch.object(testset, "blob", self.blob),
            patch.object(staff, "_seen", None),
            patch.object(staff, "_fails", {}),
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
        # 답을 보낸 뒤의 저장까지 마치고 닫는다.
        server.daemon_threads = False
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


class ServerTest(ServerCase):
    def test_비밀_글자가_없으면_아무것도_하지_않는다(self):
        for api in (judge_api, label_api, notice_api, cleanup_api):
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
        saved = json.loads(self.blob.named("/answer.ok.bicycle.json")[0])
        self.assertEqual(saved["check"], body["check"])
        self.assertIn("model", saved)
        told = issues.reply(body["check"])
        for answer in (body, saved):
            self.assertEqual({key: answer[key] for key in told}, told)

    def test_AI가_답하지_못하면_판정하지_못했다고_보낸다(self):
        _, body = self.shoot(return_value=(None, 4.0, "ServerError"))
        self.assertEqual((body["photo"], body["issues"]), (None, []))

    def test_구글이_적은_오류는_기록에만_남긴다(self):
        failure = {"status": 503, "message": "key=abc", "seconds": 1.2}

        def ask(*_, on_failure):
            on_failure(failure)
            return GOOD, 3.0, ""

        _, body = self.shoot(side_effect=ask)
        saved = json.loads(self.blob.named("/answer.ok.bicycle.json")[0])
        self.assertEqual(saved["failures"], [failure])
        self.assertNotIn("abc", json.dumps(body))

    def test_한꺼번에_몰려도_사진과_답을_모두_저장한다(self):
        put = self.blob.put_blob

        def slow(*args, **kwargs):
            time.sleep(0.3)
            put(*args, **kwargs)

        def ask(*_, **__):
            time.sleep(0.5)
            return GOOD, 0.5, ""

        photo, people = jpeg(), 60

        class Server(ThreadingHTTPServer):
            # 기본값 5로는 한꺼번에 온 연결을 운영체제가 끊을 수 있다.
            request_queue_size = people
            daemon_threads = False

        server = Server(("127.0.0.1", 0), judge_api.handler)
        threading.Thread(target=server.serve_forever, args=(0.01,)).start()

        def send(_):
            request = urllib.request.Request(
                f"http://127.0.0.1:{server.server_port}/",
                photo,
                {"Authorization": "Bearer app"},
            )
            with urllib.request.urlopen(request, timeout=10) as reply:
                return reply.status

        with (
            patch.object(self.blob, "put_blob", slow),
            patch.object(judge_api, "ask", ask),
            patch("builtins.print") as said,
            ThreadPoolExecutor(people) as crowd,
        ):
            try:
                replies = list(crowd.map(send, range(people)))
            finally:
                server.shutdown()
                # 저장을 기다리던 요청까지 모두 끝난다.
                server.server_close()
        self.assertEqual(replies, [200] * people)
        # 저장을 포기하면 까닭을 적는다.
        said.assert_not_called()
        self.assertEqual(len(self.blob.files), people * 2)

    def test_위치_정보는_저장하지_않는다(self):
        photo = jpeg(location=True)
        self.assertTrue(Image.open(io.BytesIO(photo)).getexif().get_ifd(0x8825))
        self.shoot(photo)
        saved = Image.open(io.BytesIO(self.blob.named("/photo.jpg")[0]))
        self.assertFalse(dict(saved.getexif()))

    def test_저장소가_고장_나도_답은_보낸다(self):
        self.blob.broken = lambda: 1 / 0

        def ask(*_, **__):
            time.sleep(0.05)
            return GOOD, 1.0, ""

        status, body = self.shoot(side_effect=ask)
        self.assertEqual((status, body["id"]), (200, None))
        self.assertEqual(body["check"]["where"], "보도")

    def test_저장이_끝나기_전에_답부터_보내고_저장도_마친다(self):
        may_save = threading.Event()
        self.blob.broken = lambda: may_save.wait(5)
        handler = judge_api.handler
        server = ThreadingHTTPServer(("127.0.0.1", 0), handler)
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)
        threading.Thread(target=server.serve_forever, args=(0.01,)).start()
        request = urllib.request.Request(
            f"http://127.0.0.1:{server.server_port}/",
            jpeg(),
            {"Authorization": "Bearer app"},
        )
        with patch.object(judge_api, "ask", return_value=(GOOD, 1.0, "")):
            with urllib.request.urlopen(request, timeout=3) as res:
                body = json.loads(res.read())
        self.assertEqual(body["check"]["where"], "보도")
        self.assertEqual(self.blob.files, {})
        may_save.set()
        self.wait_for(lambda: len(self.blob.files) == 2)
        self.assertIn(body["id"], shots.load_all())

    def test_앱이_먼저_끊어도_저장한다(self):
        with patch.object(
            judge_api.handler, "reply", side_effect=BrokenPipeError
        ):
            with self.assertRaises(OSError):
                self.shoot()
        self.wait_for(lambda: len(self.blob.files) == 2)

    def test_어디서_시간을_썼는지_남긴다(self):
        sent = str(int((time.time() - 2) * 1000))
        for header, low, high in ((sent, 1.9, 4), ("x", None, None)):
            _, body = self.shoot(headers={"X_Sent_At": header})
            path = f"{shots.folder(body['id'])}/answer.ok.bicycle.json"
            self.wait_for(lambda: path in self.blob.files)
            times = json.loads(self.blob.files[path][0])["times"]
            self.assertEqual(times["ask"], 1.0)
            self.assertIsNotNone(times["save_photo"])
            if low is None:
                self.assertIsNone(times["upload"])
            else:
                self.assertTrue(low <= times["upload"] <= high)
        self.assertFalse(times["first"])

    def wait_for(self, ready):
        until = time.monotonic() + 3
        while not ready() and time.monotonic() < until:
            time.sleep(0.01)
        self.assertTrue(ready())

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

    def test_반납_번호를_남기고_이상한_번호는_버린다(self):
        for sent, kept in (("ab" * 16, "ab" * 16), ("../x", None), (None, None)):
            headers = {"X-Return-Id": sent} if sent else {}
            for answer in (GOOD, None):
                status, body = self.shoot(
                    headers=headers, return_value=(answer, 1.0, "")
                )
                self.assertEqual(status, 200)
                shot = shots.load_all()[body["id"]]
                self.assertEqual(shot["return"][0], kept)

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

    def test_자전거와_킥보드를_나눠_보여_준다(self):
        for device in ("bicycle", "kickboard", "kickboard", "other"):
            answer = GOOD.model_copy(update={"device": device})
            self.shoot(return_value=(answer, 1.0, ""))
        # 종류를 묻기 전에 저장한 사진과, 기기가 없는 사진
        self.put_shot(1, answer="ok")
        nothing = {"vehicle": False, "visible": False}
        self.shoot(return_value=(GOOD.model_copy(update=nothing), 1.0, ""))

        everything = ops_api.list_items("all", "")
        self.assertEqual(
            everything["devices"],
            {"bicycle": 1, "kickboard": 2, "unknown": 3},
        )
        rides = ops_api.list_items("all", "", "kickboard")
        self.assertEqual(
            [item["device"] for item in rides["items"]], ["kickboard"] * 2
        )
        self.assertEqual((rides["all"], rides["devices"]["bicycle"]), (6, 1))

    def test_다시_찍은_사진을_한_건으로_묶는다(self):
        old = self.put_shot(1, answer="ok", result="passed")
        tag = f"issue.kickboard.{'ab' * 16}"
        first = self.put_shot(2, answer=tag)
        single = self.put_shot(3, answer="ok.bicycle")
        again = self.put_shot(4, answer=tag, result="stillBlocked")
        # 묶음의 순서는 마지막 사진으로 정한다.
        returns = ops_api.list_returns()
        self.assertEqual(
            [[shot["id"] for shot in one] for one in returns],
            [[first, again], [single], [old]],
        )
        self.assertEqual(returns[0][1]["kind"], "issue")

    def test_판정을_이름에_적지_않던_때의_답도_목록에_나온다(self):
        shot_id = self.put_shot(1)
        path = f"{shots.folder(shot_id)}/answer.json"
        self.blob.files[path] = (b"{}", NOW)
        self.assertEqual(ops_api.list_returns()[0][0]["kind"], "unknown")

    def test_연_반납의_답만_따로_읽는다(self):
        cookie = self.sign_in()
        self.shoot()
        shot = ops_api.list_returns()[0][0]
        query = f"?answer={shot['id']}&file="
        found = self.send(ops_api, cookie, query + shot["file"])
        self.assertEqual(found[1]["check"]["where"], "보도")
        for file in ("photo.jpg", "../x/answer.ok.json", "review.ok.json"):
            status = self.send(ops_api, cookie, query + file)[0]
            self.assertEqual(status, 400)

    def test_종류를_빠뜨려도_나머지_답은_쓴다(self):
        answer = GOOD.model_dump(exclude={"device"})
        self.assertEqual(Check.model_validate(answer).device, "other")

    def sign_in(self, username="admin", password="ops"):
        body = json.dumps({"username": username, "password": password})
        status, headers, _ = self.fetch(ops_api, body.encode())
        cookie = headers.get("Set-Cookie", "")
        if status == 200:
            for word in ("HttpOnly", "Secure", "SameSite=Strict"):
                self.assertIn(word, cookie)
        return cookie.split(";")[0] if status == 200 else None

    def send(self, api, cookie, query="", **body):
        data = json.dumps(body).encode() if body else None
        status, _, data = self.fetch(api, data, query, Cookie=cookie)
        return status, json.loads(data)

    def hire(self, username, role):
        """계정을 만들고 비밀번호까지 바꾼 뒤의 쿠키."""
        root = self.sign_in()
        _, made = self.send(
            accounts_api, root, action="create",
            username=username, name="이름", role=role,
        )
        first = self.sign_in(username, made["password"])
        body = {"password": made["password"], "newPassword": "long-enough-1"}
        self.assertEqual(self.send(ops_api, first, **body)[0], 200)
        return self.sign_in(username, "long-enough-1")

    def test_로그인하지_않으면_사진도_목록도_볼_수_없다(self):
        shot_id = self.put_shot(5, answer="unsure")
        review = json.dumps({"id": shot_id, "verdict": "ok"}).encode()
        root = staff._root()
        old = staff.new_session("admin", root, time.time() - 9 * 3600)
        with patch.dict(os.environ, {"OPS_PASSWORD": "other"}):
            fake = staff.new_session("admin", root, time.time())
        for cookie in ("", "ops=", "ops=1.x", f"ops={old}", f"ops={fake}"):
            for query, body in (
                ("?list=todo", None),
                ("?list=returns", None),
                (f"?answer={shot_id}&file=answer.ok.json", None),
                (f"?photo={shot_id}", None),
                ("", review),
            ):
                status, _, _ = self.fetch(ops_api, body, query, Cookie=cookie)
                self.assertEqual(status, 401)
        self.assertEqual(len(self.blob.files), 2)

    def test_비밀번호가_다르거나_없으면_들이지_않는다(self):
        self.assertIsNone(self.sign_in(password="x"))
        self.assertIsNone(self.sign_in(password=1))
        self.assertIsNone(self.sign_in(username="nobody"))
        with patch.dict(os.environ):
            del os.environ["OPS_PASSWORD"]
            self.assertIsNone(self.sign_in(password=""))

    def test_예전_모양의_로그인은_다시_로그인하게_한다(self):
        until = str(int(time.time()) + 3600)
        old = f"ops={until}.{staff._sign(until)}"
        self.assertEqual(self.send(ops_api, old, "?me=1")[0], 401)

    def test_다섯_번_틀리면_맞아도_잠시_막는다(self):
        for _ in range(5):
            self.sign_in(password="x")
        self.assertIsNone(self.sign_in())
        with patch.object(staff, "LOCK_SECONDS", -1):
            self.assertIsNotNone(self.sign_in())

    def test_역할마다_할_수_있는_일이_표와_같다(self):
        shot = self.put_shot(5, answer="unsure")
        self.blob.files["testset/items.json"] = (b"[]", NOW)
        table = {
            "field": (403, 403, 403, 403, 403),
            "reviewer": (200, 200, 403, 403, 403),
            "manager": (200, 200, 200, 403, 403),
            "sysadmin": (200, 200, 200, 200, 200),
        }
        self.assertEqual(set(table), set(staff.ROLES))
        for role, expected in table.items():
            with self.subTest(role):
                self.blob.files.pop(f"{shots.folder(shot)}/review.ok.json", 0)
                self.blob.files.pop(f"{shots.folder(shot)}/review.road.json", 0)
                cookie = self.hire(f"some-{role}", role)
                got = (
                    self.send(ops_api, cookie, "?list=todo")[0],
                    self.send(ops_api, cookie, id=shot, verdict="ok")[0],
                    self.send(ops_api, cookie, id=shot, verdict="road")[0],
                    self.send(accounts_api, cookie)[0],
                    self.send(tests_api, cookie)[0],
                )
                self.assertEqual(got, expected)
        reviewer = self.sign_in("some-reviewer", "long-enough-1")
        for api, body in (
            (accounts_api, {"action": "create", "username": "abc",
                            "name": "a", "role": "sysadmin"}),
            (accounts_api, {"action": "role", "username": "some-reviewer",
                            "role": "sysadmin"}),
            (tests_api, {"name": "a"}),
            (tests_api, {"answers": {}}),
        ):
            self.assertEqual(self.send(api, reviewer, **body)[0], 403)

    def test_누가_판정했는지_남긴다(self):
        shot = self.put_shot(5, answer="unsure")
        cookie = self.hire("mina", "reviewer")
        self.send(ops_api, cookie, id=shot, verdict="ok")
        saved = json.loads(self.blob.named("/review.ok.json")[0])
        self.assertEqual(saved["by"], "mina")

    def test_임시_비밀번호로는_비밀번호만_바꿀_수_있다(self):
        root = self.sign_in()
        _, made = self.send(
            accounts_api, root, action="create",
            username="mina", name="미나", role="sysadmin",
        )
        cookie = self.sign_in("mina", made["password"])
        self.assertTrue(self.send(ops_api, cookie, "?me=1")[1]["mustChange"])
        self.assertEqual(self.send(accounts_api, cookie)[0], 403)
        for new in ("short", made["password"], None):
            body = {"password": made["password"], "newPassword": new}
            self.assertEqual(self.send(ops_api, cookie, **body)[0], 400)

    def test_정지와_로그아웃과_다시_만들기는_쓰던_로그인을_끊는다(self):
        root = self.sign_in()
        for action in ("suspend", "logout", "reset"):
            with self.subTest(action):
                name = f"one-{action}"
                cookie = self.hire(name, "manager")
                self.assertEqual(self.send(ops_api, cookie, "?me=1")[0], 200)
                body = {"username": name, "action": action}
                self.assertEqual(
                    self.send(accounts_api, root, **body)[0], 200
                )
                self.assertEqual(self.send(ops_api, cookie, "?me=1")[0], 401)
        self.assertIsNone(self.sign_in("one-suspend", "long-enough-1"))
        self.assertIsNotNone(self.sign_in("one-logout", "long-enough-1"))
        self.assertIsNone(self.sign_in("one-reset", "long-enough-1"))
        body = {"username": "one-suspend", "action": "resume"}
        self.send(accounts_api, root, **body)
        self.assertIsNotNone(self.sign_in("one-suspend", "long-enough-1"))

    def test_기본_관리자와_자기_계정은_바꿀_수_없다(self):
        cookie = self.hire("boss", "sysadmin")
        for target in ("admin", "boss", "nobody", None):
            for action in ("suspend", "reset", "role"):
                body = {"username": target, "action": action,
                        "role": "reviewer"}
                self.assertEqual(
                    self.send(accounts_api, cookie, **body)[0], 400
                )
        for username in ("admin", "boss", "A", "../x", "a.b"):
            body = {"action": "create", "username": username,
                    "name": "a", "role": "reviewer"}
            self.assertEqual(self.send(accounts_api, cookie, **body)[0], 400)

    def test_비밀번호는_저장소에도_목록에도_그대로_두지_않는다(self):
        self.hire("mina", "reviewer")
        stored = b"".join(data for data, _ in self.blob.files.values())
        self.assertNotIn(b"long-enough-1", stored)
        _, value = self.send(accounts_api, self.sign_in())
        self.assertNotIn("hash", json.dumps(value))
        self.assertNotIn("salt", json.dumps(value))

    def test_동시에_바꾸면_늦은_쪽을_거절한다(self):
        self.hire("mina", "reviewer")
        number, _ = staff.load()
        put = self.blob.put_blob

        def beaten(path, body, **options):
            put(path, b'{"accounts": {}, "log": []}', **options)
            put(path, body, **options)

        with patch.object(self.blob, "put_blob", beaten):
            with self.assertRaises(staff.Refused):
                staff.manage("admin", "mina", "suspend")
        self.assertIn(staff._path(number + 1), self.blob.files)

    def test_다른_인스턴스에서_바꾼_것을_따라잡는다(self):
        cookie = self.hire("mina", "reviewer")
        before = staff.load()
        staff.manage("admin", "mina", "suspend")
        with patch.object(staff, "_seen", before):
            with patch.object(staff, "FRESH_SECONDS", 0):
                self.assertEqual(self.send(ops_api, cookie, "?me=1")[0], 401)

    def put_tests(self):
        wants = {"a": ["ok"], "b": ["tactile", "crosswalk"], "c": []}
        items = [{"name": name, "want": want} for name, want in wants.items()]
        files = self.blob.files
        files["testset/items.json"] = (json.dumps(items).encode(), NOW)
        for name in wants:
            files[f"testset/photos/{name}.jpg"] = (jpeg(), NOW)

    def test_시험_한_장을_묻고_답을_돌려준다(self):
        self.put_tests()
        bad = GOOD.model_copy(update={"on_tactile": True, "fallen": True})
        for reply, expected in (
            ({"return_value": (bad, 1.24, "")}, (200, "tactile")),
            ({"return_value": (None, 9.0, "Down")}, (200, "none")),
            ({"side_effect": Stopped("한도")}, (429, None)),
        ):
            with (
                patch.object(tests_api, "ask", **reply),
                patch.object(tests_api, "connect"),
            ):
                status, value = self.send(
                    tests_api, self.sign_in(), name="b"
                )
            self.assertEqual((status, value.get("found")), expected)
        for name in ("../items", 1, ""):
            status, _ = self.send(tests_api, self.sign_in(), name=name)
            self.assertEqual(status, 400)

    def test_시험_결과는_서버가_채점해_남긴다(self):
        self.put_tests()
        root = self.sign_in()
        answers = {
            "a": {"found": "tactile", "seconds": 1.0},
            "b": {"found": "crosswalk", "seconds": 5.0},
            "c": {"found": "none", "seconds": 2.0},
        }
        _, run = self.send(tests_api, root, answers=answers)
        picked = {key: run[key] for key in (
            "graded", "right", "good", "wronglyStopped", "noAnswer",
            "median", "late",
        )}
        self.assertEqual(picked, {
            "graded": 2, "right": 1, "good": 1, "wronglyStopped": 1,
            "noAnswer": 1, "median": 2.0, "late": 1,
        })
        _, value = self.send(tests_api, root)
        self.assertEqual([one["by"] for one in value["runs"]], ["admin"])
        for wrong in (
            {},
            {"zzz": answers["a"]},
            {"a": {"found": "<b>", "seconds": 1}},
            {"a": {"found": "ok", "seconds": "1"}},
        ):
            self.assertEqual(
                self.send(tests_api, root, answers=wrong)[0], 400
            )

    def test_판정하면_끝난_것으로_옮긴다(self):
        cookie = self.sign_in()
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

    def act(self, cookie, shot_id, action, worker="kim-1"):
        body = {"id": shot_id, "action": action, "worker": worker}
        return self.send(ops_api, cookie, **body)[0]

    def finish(self, cookie, shot_id, photo):
        query = f"?fixed={shot_id}"
        return self.fetch(ops_api, photo, query, Cookie=cookie)[0]

    def test_맡기는_것은_모두_하고_끝내는_것은_책임자만_한다(self):
        self.hire("kim-1", "field")
        for role, settle in (
            ("reviewer", 403), ("manager", 200), ("sysadmin", 200)
        ):
            with self.subTest(role):
                self.blob.files = {
                    path: file for path, file in self.blob.files.items()
                    if not path.startswith("shots/")
                }
                shot = self.put_shot(5, answer="issue", review="tactile")
                cookie = self.hire(f"some-{role}", role)
                self.assertEqual(self.act(cookie, shot, "assigned"), 200)
                self.assertEqual(self.act(cookie, shot, "moved"), settle)
                self.assertEqual(self.act(cookie, shot, "open"), settle)

    def test_조치는_순서대로만_바뀐다(self):
        cookie = self.sign_in()
        self.hire("kim-1", "field")
        shot = self.put_shot(5, answer="issue", review="fallen")
        for action, status in (
            ("assigned", 200), ("assigned", 409), ("moved", 200),
            ("assigned", 409), ("gone", 409), ("open", 200),
            ("assigned", 200), ("gone", 200), ("../x", 400), ([], 400),
        ):
            self.assertEqual(self.act(cookie, shot, action), status, action)
        self.assertEqual(ops_api.list_returns()[0][0]["action"], "gone")
        saved = json.loads(self.blob.named("/action.gone.kim-1.json")[0])
        self.assertEqual(saved["by"], "admin")

    def test_문제로_판정한_것만_조치한다(self):
        cookie = self.sign_in()
        fine = self.put_shot(1, answer="ok", review="ok")
        waiting = self.put_shot(2, answer="issue", result="skipped")
        missing = "20261227T040000-0000000f"
        for shot in (fine, waiting, missing):
            self.assertEqual(self.act(cookie, shot, "assigned"), 409)
        self.assertEqual(self.act("", fine, "assigned"), 401)

    def test_현장_담당은_맡은_건만_보고_끝낸다(self):
        root = self.sign_in()
        kim, lee = self.hire("kim-1", "field"), self.hire("lee", "field")
        mine = self.put_shot(1, answer="issue", review="tactile")
        other = self.put_shot(2, answer="issue", review="road")
        self.assertEqual(self.act(root, mine, "assigned"), 200)
        self.assertEqual(self.act(root, other, "assigned", "lee"), 200)

        def seen(cookie):
            _, value = self.send(ops_api, cookie, "?list=mine")
            return [item["id"] for item in value["items"]]

        def photo(cookie, shot_id):
            query = f"?photo={shot_id}"
            return self.fetch(ops_api, None, query, Cookie=cookie)[0]

        self.assertEqual((seen(kim), seen(lee)), ([mine], [other]))
        self.assertEqual((photo(kim, mine), photo(kim, other)), (200, 403))
        for query in ("returns", "todo", "all", "done"):
            status = self.send(ops_api, kim, f"?list={query}")[0]
            self.assertEqual(status, 403)
        # 사진 없이 끝내거나, 남의 건을 끝내거나, 남에게 맡길 수 없다.
        for shot, action in (
            (mine, "moved"), (mine, "open"), (mine, "assigned"),
            (other, "gone"),
        ):
            self.assertEqual(self.act(kim, shot, action), 403)
        self.assertEqual(self.finish(kim, other, jpeg()), 403)
        self.assertEqual(self.finish(kim, mine, b"not a photo"), 400)
        self.assertEqual(self.finish(root, mine, jpeg()), 403)
        self.assertEqual(self.finish("", mine, jpeg()), 401)

        self.assertEqual(self.finish(kim, mine, jpeg(location=True)), 200)
        self.assertEqual(self.act(lee, other, "gone"), 200)
        self.assertEqual((seen(kim), seen(lee)), ([], []))
        self.assertEqual(photo(kim, mine), 403)
        self.assertEqual(self.finish(kim, mine, jpeg()), 403)
        after = self.fetch(ops_api, None, f"?after={mine}", Cookie=root)
        self.assertEqual(after[0], 200)
        with Image.open(io.BytesIO(after[2])) as saved:
            self.assertEqual(dict(saved.getexif()), {})
        shot = {one[0]["id"]: one[0] for one in ops_api.list_returns()}[mine]
        self.assertEqual(
            (shot["action"], shot["worker"], shot["after"]),
            ("moved", "kim-1", True),
        )
        # 다시 열면 맡은 사람과 옮긴 뒤 사진이 새 조치에 남지 않는다.
        self.act(root, mine, "open")
        shot = shots.load_one(mine)
        self.assertEqual((shots.worker(shot), shot["after"][0]), (None, None))

    def test_쓰고_있는_현장_담당에게만_맡긴다(self):
        root = self.sign_in()
        self.hire("kim-1", "field")
        self.hire("mina", "reviewer")
        shot = self.put_shot(1, answer="issue", review="road")
        for worker in ("mina", "nobody", None, [], "../x"):
            self.assertEqual(self.act(root, shot, "assigned", worker), 400)
        self.send(accounts_api, root, action="suspend", username="kim-1")
        self.assertEqual(self.act(root, shot, "assigned"), 400)

    def undo(self, cookie, shot_id, name):
        return self.send(ops_api, cookie, id=shot_id, undo=name)[0]

    def test_방금_내가_한_일만_되돌린다(self):
        self.hire("kim-1", "field")
        mina, jun = self.hire("mina", "reviewer"), self.hire("jun", "reviewer")
        boss = self.hire("boss", "manager")
        shot = self.put_shot(5, answer="unsure")
        self.assertEqual(self.undo(mina, shot, "review"), 403)
        self.send(ops_api, mina, id=shot, verdict="road")
        self.act(mina, shot, "assigned")
        for cookie, name, status in (
            ("", "action", 401), (jun, "action", 403), (boss, "action", 403),
            (mina, "../x", 400), (mina, "review", 409),
            (mina, "action", 200), (mina, "action", 409),
            (jun, "review", 403), (mina, "review", 200),
            (mina, "review", 403),
        ):
            self.assertEqual(self.undo(cookie, shot, name), status, name)
        # 되돌리면 볼 것으로 돌아오고, 누가 무엇을 했는지는 남는다.
        found = ops_api.list_returns()[0][0]
        self.assertEqual((found["verdict"], found["action"]), (None, "open"))
        self.assertEqual(len(self.blob.named("/review.road.json")), 1)
        status, _ = self.send(ops_api, jun, id=shot, verdict="ok")
        self.assertEqual(status, 200)
        self.assertEqual(ops_api.list_returns()[0][0]["verdict"], "ok")

    def test_현장_담당이_끝낸_것은_되돌리기로_열리지_않는다(self):
        kim, boss = self.hire("kim-1", "field"), self.hire("boss", "manager")
        shot = self.put_shot(5, answer="issue", review="road")
        self.act(boss, shot, "assigned")
        self.assertEqual(self.undo(kim, shot, "action"), 403)
        self.act(kim, shot, "gone")
        self.assertEqual(self.undo(boss, shot, "action"), 403)

    def test_10분이_지나면_되돌리지_못한다(self):
        mina = self.hire("mina", "reviewer")
        shot = self.put_shot(5, answer="unsure")
        self.send(ops_api, mina, id=shot, verdict="ok")
        with patch.object(ops_api, "UNDO_FOR", timedelta(0)):
            self.assertEqual(self.undo(mina, shot, "review"), 403)
        self.assertEqual(self.undo(mina, shot, "review"), 200)

    def test_서버가_쓰는_파일을_모두_올린다(self):
        here = ops_api.PAGE.parent
        sent = re.findall(r"!/(\w+)\.py", (here / ".vercelignore").read_text())
        files = [*here.glob("api/*.py"), *(here / f"{n}.py" for n in sent)]
        for file in files:
            for name in re.findall(
                r"^\s*(?:import|from) (\w+)", file.read_text(), re.M
            ):
                if (here / f"{name}.py").exists():
                    self.assertIn(name, sent, file.name)

    def test_다시_찍어_바로잡은_건은_조치할_것이_아니다(self):
        tag = f"issue.kickboard.{'ab' * 16}"
        self.put_shot(1, answer=tag, review="tactile")
        self.put_shot(2, answer=tag.replace("issue", "ok"), result="passed")
        self.assertEqual(ops_api.list_items("all", "")["fixes"], 0)
        self.put_shot(3, answer="issue", review="road")
        self.put_shot(4, answer="issue", review="road", action="assigned")
        self.put_shot(6, answer="issue", review="road", action="moved")
        found = ops_api.list_items("all", "")
        self.assertEqual(found["fixes"], 2)
        self.assertEqual(
            [shot["last"] for shot in found["items"]],
            [True, True, True, True, False],
        )

    def test_화면의_기한과_조치가_서버와_같다(self):
        page = ops_api.PAGE.read_text()
        self.assertIn('FIX_HOURS = { ...byCode("fixHours"), unclear: 3 }', page)
        listed = {issue.code: issue.fixHours for issue in issues.ALL}
        self.assertEqual({**listed, "unclear": 3}, shots.FIX_HOURS)
        block = page.split("const ACTIONS = {")[1].split("};")[0]
        names = set(re.findall(r"(\w+): \[", block))
        self.assertEqual(names, set(shots.NEXT_ACTIONS))

    def test_앱이_보낸_사진은_볼_까닭이_없어도_모두_보인다(self):
        cookie = self.sign_in()
        passed = self.put_shot(1, answer="ok", result="passed")
        unfinished = self.put_shot(2, answer="missing")
        unanswered = self.put_shot(3)
        _, value = self.send(ops_api, cookie, "?list=all")
        ids = [item["id"] for item in value["items"]]
        self.assertEqual(ids, [unanswered, unfinished, passed])
        self.assertEqual(value["all"], 3)
        results = [item["result"] for item in value["items"]]
        self.assertEqual(results, [None, None, "passed"])

    def test_모든_사진은_이어서_더_볼_수_있다(self):
        cookie = self.sign_in()
        ids = [self.put_shot(last, answer="ok") for last in range(1, 26)]
        _, first = self.send(ops_api, cookie, "?list=all")
        last = first["items"][-1]["id"]
        _, more = self.send(ops_api, cookie, f"?list=all&before={last}")
        seen = [item["id"] for item in first["items"] + more["items"]]
        self.assertEqual(seen, ids[::-1])
        self.assertFalse(more["more"])

    def test_화면의_판정_버튼과_서버가_받는_판정이_같다(self):
        page = ops_api.PAGE.read_text()
        block = page.split("const VERDICTS = {")[1].split("}")[0]
        self.assertIn('...byCode("name")', block)
        first, *rest = re.findall(r"(\w+):", block)
        self.assertEqual((first, *issues.CODES, *rest), shots.VERDICTS)

    def test_화면에_문제_목록이_그대로_들어간다(self):
        page = self.fetch(ops_api)[2].decode()
        text = page.split("const LIST = ")[1].split(";\n")[0]
        listed = [issue.model_dump() for issue in issues.ALL]
        self.assertEqual(json.loads(text), listed)
        self.assertNotIn("ISSUE_LIST", page)

    def test_목록의_칸은_모두_AI가_답하는_칸이다(self):
        fields = [issue.field for issue in issues.ALL if issue.field]
        self.assertLessEqual(set(fields), set(Check.model_fields))
        self.assertEqual(len(set(fields)), len(fields))
        codes = {issue.code for issue in issues.ALL}
        self.assertEqual(len(codes), len(issues.ALL))

    def test_기기가_없는_사진은_답에_적는다(self):
        nothing = GOOD.model_copy(update={"vehicle": False, "visible": False})
        self.shoot(return_value=(nothing, 1.0, ""))
        self.assertEqual(len(self.blob.named("/answer.missing.none.json")), 1)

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
