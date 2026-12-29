"""구글 푸시(FCM)로 안드로이드 알림창에 알림을 띄운다.

키를 넣지 않았으면 보내지 않는다. 부르는 법은 push.py와 같다.
"""

import json
import os
import re
import time

import httpx2
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import padding

import push

SECRET = "FCM_ACCOUNT"
# 구글은 모양을 약속하지 않는다. 엉뚱하게 긴 값만 거른다.
DEVICE = re.compile(r"[\w:-]{16,300}", re.ASCII)
SIGN_IN = "https://oauth2.googleapis.com/token"
SCOPE = "https://www.googleapis.com/auth/firebase.messaging"
# 앱이 만드는 알림 묶음의 이름. LateNotice.kt와 같아야 한다.
CHANNEL = "late_notice"


def is_ready() -> bool:
    return bool(os.environ.get(SECRET))


def is_device(text) -> bool:
    return isinstance(text, str) and DEVICE.fullmatch(text) is not None


def make_pass(account: dict, now: float) -> str:
    """구글에 보일 증표(JWT). 이것으로 한 번 쓸 출입증을 받는다."""
    key = serialization.load_pem_private_key(
        account["private_key"].encode(), password=None
    )
    claims = {
        "iss": account["client_email"],
        "scope": SCOPE,
        "aud": SIGN_IN,
        "iat": int(now),
        "exp": int(now) + 600,
    }
    body = push.join_parts({"alg": "RS256", "typ": "JWT"}, claims)
    signature = key.sign(body.encode(), padding.PKCS1v15(), hashes.SHA256())
    return f"{body}.{push.to_text(signature)}"


def _message(device: str, notice_id: str, title: str, body: str, link: str | None):
    message = {
        "fid": device,
        "android": {
            # 지금 닿지 않으면 버린다. 나중에 오면 이미 떠난 뒤다.
            "ttl": "0s",
            "priority": "HIGH",
            "notification": {
                "title": title,
                "body": body,
                "channel_id": CHANNEL,
                # 앱이 살아 있어 스스로 띄운 알림과 겹치지 않게 번호를 맞춘다.
                "tag": notice_id,
            },
        },
    }
    if link:
        message["data"] = {"link": link}
    return {"message": message}


def send(
    device: str, notice_id: str, title: str, body: str, link: str | None = None
) -> bool:
    """구글이 받았으면 True. 기기에 떴는지는 알 수 없다."""
    account = json.loads(os.environ[SECRET])
    with httpx2.Client(timeout=5) as client:
        signed_in = client.post(
            SIGN_IN,
            data={
                "grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
                "assertion": make_pass(account, time.time()),
            },
        )
        if signed_in.status_code != 200:
            print(f"푸시 로그인 거절: {signed_in.status_code}", flush=True)
            return False
        reply = client.post(
            "https://fcm.googleapis.com/v1/projects/"
            f"{account['project_id']}/messages:send",
            headers={"authorization": f"Bearer {signed_in.json()['access_token']}"},
            json=_message(device, notice_id, title, body, link),
        )
    if reply.status_code != 200:
        # 답에 기기 주소가 섞일 수 있어 숫자만 적는다.
        print(f"푸시 거절: {reply.status_code}", flush=True)
    return reply.status_code == 200
