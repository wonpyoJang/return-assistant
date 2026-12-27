"""30일이 지난 사진과 답을 지운다. Vercel이 날마다 부른다."""

from datetime import datetime, timezone

import shots
from web import JsonHandler


class handler(JsonHandler):
    def do_GET(self):
        if not self.allowed("CRON_SECRET"):
            return
        deleted = shots.delete_old(datetime.now(timezone.utc))
        print(f"지운 파일 {deleted}개", flush=True)
        self.reply(200, {"deleted": deleted})
