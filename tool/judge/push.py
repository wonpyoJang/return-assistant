"""애플 푸시(APNs)로 아이폰 알림센터에 알림을 띄운다.

키를 넣지 않았으면 보내지 않는다. 그때는 앱이 스스로 띄우는 알림만 남는다.
"""

import base64
import json
import os
import re
import time

import httpx2
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec, utils

# 개발용으로 서명한 앱의 주소만 받는다. 앱스토어나 TestFlight로 나눠 주면
# https://api.push.apple.com 으로 바꾼다.
HOST = "https://api.sandbox.push.apple.com"
APP = "dev.sample.returnAssistant"
SECRETS = ("APNS_KEY", "APNS_KEY_ID", "APNS_TEAM_ID")
# 애플은 길이를 약속하지 않는다. 주소에 넣는 값이라 글자만 가린다.
DEVICE = re.compile(r"(?:[0-9a-f]{2}){16,200}")
# 애플은 20분보다 자주 바뀌거나 60분이 넘은 토큰을 거절한다.
PASS_SECONDS = 30 * 60


def is_ready() -> bool:
    return all(os.environ.get(name) for name in SECRETS)


def is_device(text) -> bool:
    return isinstance(text, str) and DEVICE.fullmatch(text) is not None


def to_text(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def join_parts(*parts: dict) -> str:
    """토큰(JWT)에서 서명할 앞부분."""
    return ".".join(to_text(json.dumps(part).encode()) for part in parts)


def make_pass(now: float) -> str:
    """애플에 보일 토큰(JWT). 서버가 여러 대여도 30분 동안 같은 값이 나온다."""
    key = serialization.load_pem_private_key(
        os.environ["APNS_KEY"].encode(), password=None
    )
    head = {"alg": "ES256", "kid": os.environ["APNS_KEY_ID"]}
    made_at = int(now // PASS_SECONDS * PASS_SECONDS)
    claims = {"iss": os.environ["APNS_TEAM_ID"], "iat": made_at}
    body = join_parts(head, claims)
    signature = key.sign(
        body.encode(), ec.ECDSA(hashes.SHA256(), deterministic_signing=True)
    )
    r, s = utils.decode_dss_signature(signature)
    return f"{body}.{to_text(r.to_bytes(32, 'big') + s.to_bytes(32, 'big'))}"


def send(
    device: str, notice_id: str, title: str, body: str, link: str | None = None
) -> bool:
    """애플이 받았으면 True. 휴대폰에 떴는지는 애플도 알려 주지 않는다."""
    with httpx2.Client(http2=True, timeout=5) as client:
        reply = client.post(
            f"{HOST}/3/device/{device}",
            headers={
                "authorization": f"bearer {make_pass(time.time())}",
                "apns-topic": APP,
                "apns-push-type": "alert",
                # 지금 닿지 않으면 버린다. 나중에 오면 이미 떠난 뒤다.
                "apns-expiration": "0",
                # 앱이 살아 있어 스스로 띄운 알림과 겹치지 않게 번호를 맞춘다.
                "apns-collapse-id": notice_id,
            },
            json={
                "aps": {
                    "alert": {"title": title, "body": body},
                    "sound": "default",
                }
            }
            | ({"link": link} if link else {}),
        )
    if reply.status_code != 200:
        # 푸시 주소는 남기지 않는다. 애플이 준 까닭만 적는다.
        print(f"푸시 거절: {reply.status_code} {reply.text[:80]}", flush=True)
    return reply.status_code == 200
