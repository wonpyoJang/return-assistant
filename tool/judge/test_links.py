import importlib
import json
import os
from pathlib import Path
from unittest.mock import patch

from test_server import ServerCase

HERE = Path(__file__).parent
apple_api = importlib.import_module("api.apple_links")
android_api = importlib.import_module("api.android_links")
CERT = ":".join(["AB"] * 32)


class LinksTest(ServerCase):
    def read(self, api, **values):
        with patch.dict(os.environ, values):
            status, headers, data = self.fetch(api)
        self.assertEqual(headers["Content-Type"], "application/json")
        return status, json.loads(data)

    def test_아이폰은_자전거_주소만_앱으로_연다(self):
        status, found = self.read(apple_api, APNS_TEAM_ID="TEAM123456")
        self.assertEqual(status, 200)
        [detail] = found["applinks"]["details"]
        self.assertEqual(detail["appIDs"], ["TEAM123456.dev.sample.returnAssistant"])
        self.assertEqual(detail["components"], [{"/": "/b/*"}])

    def test_안드로이드에_앱과_서명을_알린다(self):
        status, [found] = self.read(android_api, ANDROID_CERT_SHA256=CERT)
        self.assertEqual(status, 200)
        self.assertEqual(
            found["relation"], ["delegate_permission/common.handle_all_urls"]
        )
        self.assertEqual(found["target"]["sha256_cert_fingerprints"], [CERT])

    def test_값이_없거나_틀리면_잇지_않는다(self):
        for wrong in ("", "abc", 'A"},{"'):
            for api, name in (
                (apple_api, "APNS_TEAM_ID"),
                (android_api, "ANDROID_CERT_SHA256"),
            ):
                with self.subTest(name=name, wrong=wrong):
                    self.assertEqual(self.read(api, **{name: wrong})[0], 404)

    def test_앱의_이름이_실제_앱과_같다(self):
        root = HERE.parent.parent
        xcode = (root / "ios/Runner.xcodeproj/project.pbxproj").read_text()
        gradle = (root / "android/app/build.gradle.kts").read_text()
        self.assertIn(f"PRODUCT_BUNDLE_IDENTIFIER = {apple_api.APP};", xcode)
        self.assertIn(f'applicationId = "{android_api.APP}"', gradle)

    def test_주소표가_가리키는_파일이_있다(self):
        for rule in json.loads((HERE / "vercel.json").read_text())["rewrites"]:
            to = rule["destination"]
            file = HERE / (f"{to[1:]}.py" if to.startswith("/api/") else f"public{to}")
            self.assertTrue(file.exists(), to)
