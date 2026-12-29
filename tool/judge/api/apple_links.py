"""아이폰이 이 도메인의 링크를 앱으로 열어도 되는지 묻는 파일."""

import os
import re

from web import JsonHandler

APP = "dev.sample.returnAssistant"


class handler(JsonHandler):
    def do_GET(self):
        team = os.environ.get("APNS_TEAM_ID", "")
        if not re.fullmatch(r"[A-Z0-9]{10}", team):
            return self.reply(404, {"error": "아직 앱을 잇지 않았습니다"})
        # QR에 적는 주소만 연다. 관리 화면이 앱으로 열리면 안 된다.
        links = {"appIDs": [f"{team}.{APP}"], "components": [{"/": "/b/*"}]}
        self.reply(200, {"applinks": {"details": [links]}})
