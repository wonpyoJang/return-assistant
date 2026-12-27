import io
import json
import threading
import unittest
import urllib.error
import urllib.request
from http.server import ThreadingHTTPServer
from unittest.mock import patch

from PIL import Image

import phone
from check import Check
from judge import Stopped

GOOD = Check(
    vehicle=True,
    where="보도",
    visible=True,
    on_tactile=False,
    blocks_crosswalk=False,
    fallen=False,
    on_road=False,
)


def jpeg() -> bytes:
    out = io.BytesIO()
    Image.new("RGB", (40, 30)).save(out, "JPEG")
    return out.getvalue()


class PhoneTest(unittest.TestCase):
    def setUp(self):
        handler = phone.make_handler(None, "secret", limit=1)
        self.server = ThreadingHTTPServer(("127.0.0.1", 0), handler)
        threading.Thread(
            target=self.server.serve_forever, args=(0.01,)
        ).start()
        self.addCleanup(self.server.server_close)
        self.addCleanup(self.server.shutdown)

    def ask(self, path, body=None):
        url = f"http://127.0.0.1:{self.server.server_port}{path}"
        try:
            with urllib.request.urlopen(url, body, timeout=5) as res:
                return res.status, res.read()
        except urllib.error.HTTPError as error:
            with error:
                return error.code, error.read()

    def test_비밀_주소를_모르면_열리지_않는다(self):
        self.assertEqual(self.ask("/")[0], 404)
        self.assertEqual(self.ask("/judge", jpeg())[0], 404)
        self.assertEqual(self.ask("/secret/")[0], 200)

    def test_정한_장수까지만_보낸다(self):
        with patch.object(phone, "check", return_value=(GOOD, 1.0, "")) as m:
            status, body = self.ask("/secret/judge", jpeg())
            self.assertEqual((status, json.loads(body)["left"]), (200, 0))
            self.assertEqual(self.ask("/secret/judge", jpeg())[0], 429)
        self.assertEqual(m.call_count, 1)

    def test_사진이_아니면_보내지_않는다(self):
        with patch.object(phone, "check") as m:
            self.assertEqual(self.ask("/secret/judge", b"hello")[0], 400)
        m.assert_not_called()

    def test_거절_내용을_휴대폰에_보이지_않는다(self):
        with patch.object(phone, "check", side_effect=Stopped("key=abc")):
            status, body = self.ask("/secret/judge", jpeg())
        self.assertEqual(status, 502)
        self.assertNotIn(b"abc", body)


if __name__ == "__main__":
    unittest.main()
