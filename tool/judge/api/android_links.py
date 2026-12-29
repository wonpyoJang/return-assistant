"""안드로이드가 이 도메인의 링크를 앱으로 열어도 되는지 묻는 파일."""

import os
import re

from web import JsonHandler

APP = "dev.sample.return_assistant"


class handler(JsonHandler):
    def do_GET(self):
        # 앱을 서명한 인증서의 지문. 비밀은 아니지만 서명 키마다 다르다.
        fingerprint = os.environ.get("ANDROID_CERT_SHA256", "")
        if not re.fullmatch(r"(?:[0-9A-F]{2}:){31}[0-9A-F]{2}", fingerprint):
            return self.reply(404, {"error": "아직 앱을 잇지 않았습니다"})
        app = {
            "namespace": "android_app",
            "package_name": APP,
            "sha256_cert_fingerprints": [fingerprint],
        }
        permission = "delegate_permission/common.handle_all_urls"
        self.reply(200, [{"relation": [permission], "target": app}])
