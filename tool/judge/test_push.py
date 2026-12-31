import base64
import json
import os
import threading
import unittest
from unittest.mock import patch

import httpx2
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec, padding, rsa, utils

import fcm
import push
import shots
from check import Check
from test_server import GOOD, NOW, ServerCase, notice_api

DEVICE = "ab" * 32
WORDS = {"title": "차도에 있어요", "body": "옮겨 주세요."}
KEY = ec.generate_private_key(ec.SECP256R1())
SECRETS = {
    "APNS_KEY": KEY.private_bytes(
        serialization.Encoding.PEM,
        serialization.PrivateFormat.PKCS8,
        serialization.NoEncryption(),
    ).decode(),
    "APNS_KEY_ID": "KEY1234567",
    "APNS_TEAM_ID": "TEAM123456",
}

PASS = "sample-pass"
GOOGLE_KEY = rsa.generate_private_key(public_exponent=65537, key_size=2048)
ACCOUNT = {
    "project_id": "sample",
    "client_email": "push@sample.example",
    "private_key": GOOGLE_KEY.private_bytes(
        serialization.Encoding.PEM,
        serialization.PrivateFormat.PKCS8,
        serialization.NoEncryption(),
    ).decode(),
}


def parts_of(jwt: str) -> list[bytes]:
    return [
        base64.urlsafe_b64decode(part + "=" * (-len(part) % 4))
        for part in jwt.split(".")
    ]


def on(**facts) -> Check:
    return GOOD.model_copy(update=facts)


class NoticeTest(ServerCase):
    def setUp(self):
        super().setUp()
        self.id = shots.new_id(NOW)
        for patcher in (
            patch.dict(os.environ, SECRETS),
            patch.object(notice_api, "CHECK_EVERY", 0.02),
            patch.object(notice_api, "WAIT_SECONDS", 0.1),
            patch.object(push, "send", return_value=True),
        ):
            started = patcher.start()
            self.addCleanup(patcher.stop)
        self.send = started

    def entrust(self, **changed):
        body = {"id": self.id, "device": DEVICE, "notices": {"road": WORDS}}
        return self.call(notice_api, json.dumps(body | changed).encode())

    def answer(self, check):
        headers = {"X_Shot_Id": self.id}
        self.shoot(headers=headers, return_value=(check, 6.0, ""))

    def test_맡긴_문제면_앱이_준_글로_알린다(self):
        self.answer(on(on_road=True))
        self.assertEqual(self.entrust(), (200, {"sent": True}))
        self.send.assert_called_once_with(
            DEVICE, self.id, *WORDS.values(), None
        )

    def test_안드로이드는_구글로_누르면_열_화면과_함께_보낸다(self):
        self.answer(on(on_road=True))
        android = {"os": "android", "device": "fid_" * 5, "link": "/ride"}
        with patch.object(fcm, "send", return_value=True) as send:
            self.assertEqual(self.entrust(**android), (200, {"sent": False}))
            with patch.dict(os.environ, {fcm.SECRET: "{}"}):
                self.assertEqual(self.entrust(**android), (200, {"sent": True}))
        send.assert_called_once_with(
            android["device"], self.id, *WORDS.values(), "/ride"
        )
        self.send.assert_not_called()

    def test_맡긴_뒤에_온_답도_알린다(self):
        with patch.object(notice_api, "WAIT_SECONDS", 5):
            late = threading.Timer(0.2, self.answer, [on(on_road=True)])
            late.start()
            self.assertEqual(self.entrust(), (200, {"sent": True}))
            late.join()

    def test_맡기지_않은_답은_알리지_않는다(self):
        for check in (GOOD, None, on(fallen=True), on(vehicle=False, on_road=True)):
            self.id = shots.new_id(NOW)
            self.answer(check)
            self.assertEqual(self.entrust(), (200, {"sent": False}))
        self.send.assert_not_called()

    def test_답이_오지_않으면_그만_기다린다(self):
        self.assertEqual(self.entrust(), (200, {"sent": False}))
        self.send.assert_not_called()

    def test_기기_주소를_저장하지_않는다(self):
        self.answer(on(on_road=True))
        self.entrust()
        for path, (body, _) in self.blob.files.items():
            self.assertNotIn(DEVICE, path)
            self.assertNotIn(DEVICE.encode(), body)

    def test_키가_없으면_기다리지_않고_끝낸다(self):
        with patch.dict(os.environ, {"APNS_KEY": ""}):
            with patch.object(shots, "load_one") as load:
                self.assertEqual(self.entrust(), (200, {"sent": False}))
        load.assert_not_called()

    def test_푸시나_저장소가_고장_나도_주소를_남기지_않는다(self):
        self.answer(on(on_road=True))
        with patch("builtins.print") as log:
            self.send.side_effect = httpx2.ConnectError(DEVICE)
            self.assertEqual(self.entrust(), (200, {"sent": False}))
            self.blob.broken = lambda: 1 / 0
            self.assertEqual(self.entrust(), (200, {"sent": False}))
        self.assertEqual(log.call_count, 2)
        self.assertNotIn(DEVICE, str(log.call_args_list))

    def test_모양이_다르면_받지_않는다(self):
        long = WORDS | {"body": "가" * (notice_api.MAX_BODY + 1)}
        for changed in (
            {"id": "../x"},
            {"device": "../../3/device/ab"},
            {"device": None},
            {"os": "web"},
            {"os": ["ios"]},
            {"os": "android", "device": "가" * 20},
            {"link": "https://example.com/b/A1234"},
            {"link": "//example.com"},
            {"link": 1},
            {"notices": {}},
            {"notices": {"ok": WORDS}},
            {"notices": {"road": long}},
            {"notices": {"road": {"title": "글"}}},
        ):
            self.assertEqual(self.entrust(**changed)[0], 400, changed)
        self.send.assert_not_called()


class PushTest(unittest.TestCase):
    def setUp(self):
        patcher = patch.dict(os.environ, SECRETS)
        patcher.start()
        self.addCleanup(patcher.stop)

    def test_토큰을_애플이_정한_모양으로_서명한다(self):
        body, _, signature = push.make_pass(3_700).rpartition(".")
        head, claims, raw = (
            base64.urlsafe_b64decode(part + "=" * (-len(part) % 4))
            for part in (*body.split("."), signature)
        )
        self.assertEqual(json.loads(head), {"alg": "ES256", "kid": "KEY1234567"})
        self.assertEqual(json.loads(claims), {"iss": "TEAM123456", "iat": 3_600})
        self.assertEqual(len(raw), 64)
        r, s = (int.from_bytes(half, "big") for half in (raw[:32], raw[32:]))
        KEY.public_key().verify(
            utils.encode_dss_signature(r, s),
            body.encode(),
            ec.ECDSA(hashes.SHA256()),
        )

    def test_토큰은_30분마다_바뀐다(self):
        self.assertEqual(push.make_pass(3_600), push.make_pass(5_399))
        self.assertNotEqual(push.make_pass(3_600), push.make_pass(5_400))

    def send(self, status, *link):
        def reply(request):
            self.asked = request
            return httpx2.Response(status, json={"reason": "BadDeviceToken"})

        client = httpx2.Client(transport=httpx2.MockTransport(reply))
        with patch.object(httpx2, "Client", return_value=client) as made:
            sent = push.send(
                DEVICE, "번호".encode().hex(), *WORDS.values(), *link
            )
        self.assertTrue(made.call_args.kwargs["http2"])
        return sent

    def test_늦으면_버리고_앱의_알림과_겹치지_않게_보낸다(self):
        self.assertTrue(self.send(200))
        self.assertEqual(str(self.asked.url), f"{push.HOST}/3/device/{DEVICE}")
        headers = self.asked.headers
        self.assertEqual(headers["apns-expiration"], "0")
        self.assertEqual(headers["apns-collapse-id"], "번호".encode().hex())
        self.assertEqual(headers["apns-topic"], push.APP)
        self.assertEqual(json.loads(self.asked.content)["aps"]["alert"], WORDS)

    def test_누르면_열_화면은_있을_때만_넣는다(self):
        self.send(200)
        self.assertNotIn("link", json.loads(self.asked.content))
        self.send(200, "/b/A1234")
        self.assertEqual(json.loads(self.asked.content)["link"], "/b/A1234")

    def test_애플이_거절하면_까닭만_적는다(self):
        with patch("builtins.print") as log:
            self.assertFalse(self.send(400))
        self.assertIn("BadDeviceToken", str(log.call_args))
        self.assertNotIn(DEVICE, str(log.call_args))


class FcmTest(unittest.TestCase):
    def setUp(self):
        patcher = patch.dict(os.environ, {fcm.SECRET: json.dumps(ACCOUNT)})
        patcher.start()
        self.addCleanup(patcher.stop)

    def test_토큰을_구글이_정한_모양으로_서명한다(self):
        jwt = fcm.make_pass(ACCOUNT, 1_000.5)
        head, claims, signature = parts_of(jwt)
        self.assertEqual(json.loads(head), {"alg": "RS256", "typ": "JWT"})
        self.assertEqual(
            json.loads(claims),
            {
                "iss": ACCOUNT["client_email"],
                "scope": fcm.SCOPE,
                "aud": fcm.SIGN_IN,
                "iat": 1_000,
                "exp": 1_600,
            },
        )
        GOOGLE_KEY.public_key().verify(
            signature,
            jwt.rpartition(".")[0].encode(),
            padding.PKCS1v15(),
            hashes.SHA256(),
        )

    def send(self, *link, sign_in=200, status=200):
        self.asked = []

        def reply(request):
            self.asked.append(request)
            if str(request.url) == fcm.SIGN_IN:
                return httpx2.Response(sign_in, json={"access_token": PASS})
            return httpx2.Response(status, json={"error": DEVICE})

        client = httpx2.Client(transport=httpx2.MockTransport(reply))
        with patch.object(httpx2, "Client", return_value=client):
            return fcm.send(DEVICE, "번호", *WORDS.values(), *link)

    def test_액세스_토큰을_받아_늦으면_버리는_알림을_보낸다(self):
        self.assertTrue(self.send("/ride"))
        _, asked = self.asked
        self.assertEqual(
            str(asked.url),
            "https://fcm.googleapis.com/v1/projects/sample/messages:send",
        )
        self.assertEqual(
            asked.headers["authorization"], f"Bearer {PASS}"
        )
        self.assertEqual(
            json.loads(asked.content)["message"],
            {
                "fid": DEVICE,
                "data": {"link": "/ride"},
                "android": {
                    "ttl": "0s",
                    "priority": "HIGH",
                    "notification": WORDS
                    | {"channel_id": fcm.CHANNEL, "tag": "번호"},
                },
            },
        )

    def test_열_화면이_없으면_넣지_않는다(self):
        self.send()
        self.assertNotIn("data", json.loads(self.asked[1].content)["message"])

    def test_구글이_거절해도_기기_주소를_남기지_않는다(self):
        for refused in ({"sign_in": 401}, {"status": 404}):
            with patch("builtins.print") as log:
                self.assertFalse(self.send(**refused))
            log.assert_called_once()
            self.assertNotIn(DEVICE, str(log.call_args))
            self.assertNotIn(ACCOUNT["client_email"], str(log.call_args))


if __name__ == "__main__":
    unittest.main()
