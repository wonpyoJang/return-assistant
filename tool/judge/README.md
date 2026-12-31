# 사진 판정 재 보기와 판정 서버

두 가지가 함께 있다. Gemini에 묻는 코드를 같이 쓰기 때문이다.

| 묶음 | 파일 | 하는 일 |
|---|---|---|
| 맥에서 재 보기 | `evaluate.py`, `score.py` | 폴더의 사진을 보내 정확도와 속도를 잰다 |
| | `phone.py`, `phone.html` | 휴대폰 브라우저로 찍어 바로 물어본다 |
| 판정 서버 | `api/` | 주소마다 파일 하나. [아래 표](#반납-앱이-쓰는-서버) |
| | `ops.html` | 관리 화면 전체. `api/ops.py`가 내보낸다 |
| | `shots.py` | 사진과 판정, 조치의 저장. 파일 이름에 상태를 적는다 |
| | `staff.py` | 계정과 역할. 권한은 여기서만 정한다 |
| | `testset.py` | 관리 화면의 AI 시험 자료와 기록 |
| | `fleet.py` | 기기 번호와 위치를 지어내는 가짜 |
| | `web.py` | 요청 확인과 응답 |
| 함께 쓰기 | `issues.json`, `issues.py` | AI가 알아보는 주차 문제의 목록. 서버와 두 화면이 함께 읽는다 |
| | `check.py` | Gemini에 사실을 하나씩 묻는다. 서버와 `phone.py`가 쓴다 |
| | `judge.py` | Gemini 연결, 사진 줄이기, 오류 종류. 여기 있는 옛 질문은 `evaluate.py`만 쓴다 |
| 서버 준비 | `upload_testset.py`, `set-key.sh`, `set-ops-password.sh`, `set-app-links.sh` | 시험 사진, Gemini 키, 관리자 비밀번호, 앱과 링크를 잇는 값을 넣는다 |

서버에 올릴 파일을 더하면 `.vercelignore`에도 적는다. 적은 것만 올라간다.

아래부터 「정한 것」까지는 맥에서 재 보는 방법이다. Gemini가 주차 사진을 얼마나 맞히고 얼마나 빨리 답하는지 재서, 제한 시간(지금 4초)을 정할 근거를 얻는다. 여기서 쓰는 옛 질문은 확신 점수도 받지만, 앱과 서버는 그 점수를 쓰지 않는다([까닭](../../docs/decisions.md)).

## 사진 준비

`photos/` 아래 정답 이름의 폴더에 넣는다. 아이폰 사진(HEIC)도 된다.

| 폴더 | 넣을 사진 |
|---|---|
| `ok` | 잘 세운 자전거. 점자블록이 옆에 보이는 것도 섞는다 |
| `tactile_paving` | 점자블록을 막은 자전거 |
| `crosswalk` | 횡단보도를 막은 자전거 |
| `unclear` | 어둡거나 흐리거나 잘린 사진 |

**직접 연출해 찍은 사진만 넣는다. 얼굴, 차량 번호, 집 주변이 나오면 안 된다.** 무료 등급으로 보낸 사진은 구글이 제품 개선에 쓰고 사람이 볼 수도 있다([약관](https://aistudio.google.com/docs/terms)). 실제 이용자 사진은 유료 등급에서만 다룬다.

보내기 전에 촬영 위치 같은 부가 정보는 지우지만, 사진에 찍힌 모습은 그대로 나간다. 사진과 결과는 Git에 올라가지 않는다.

## 실행

```bash
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/python -m unittest              # 비용 없음
.venv/bin/python evaluate.py              # 사진 수만 확인, 비용 없음
.venv/bin/python evaluate.py --send --limit 1   # 정답별 1장씩 보냄
.venv/bin/python evaluate.py --send       # 모두 보냄
```

### 키 준비

[Google AI Studio](https://aistudio.google.com/api-keys)에서 키를 만들고 맥 키체인에 넣는다. 파일이나 코드에는 적지 않는다.

```bash
# 키를 물으면 붙여 넣는다. 화면에는 보이지 않는다
security add-generic-password -a "$USER" -s gemini-api-key -w
export GEMINI_API_KEY=$(security find-generic-password -s gemini-api-key -w)
```

기본 모델은 `gemini-3.8-flash`다. 더 가벼운 모델은 `--model gemini-3.5-flash-lite`로 잰다. 무료 한도는 AI Studio에 로그인해야 보인다. 한도에 걸리면 그때까지의 결과를 저장하고 멈춘다. 분당 한도라면 `--pause`를 늘린다.

## 결과 읽는 법

- **잘 세웠는데 문제라고 함:** 가장 피해야 할 실수다. 출시 조건은 2% 이하(가정).
- **잘못 세운 것을 찾음:** 문제 종류까지 맞힌 것만 센다.
- 4초를 넘긴 답은 앱이 기다리지 않으므로 막지 않은 것으로 센다.

사진 30장으로는 흐름과 큰 실수만 볼 수 있다. 잘 세운 사진 150장에서 한 번도 틀리지 않아야 「2% 이하」라고 95% 확신으로 말할 수 있다.

AI가 적은 확신 0.9는 90% 맞는다는 보장이 아니다. 그래서 기준마다 실제로 틀린 수를 함께 본다.

## 정한 것

- `evaluate.py`는 답이 없거나 서버 오류가 나도 다시 묻지 않는다. 모델이 첫 답에서 얼마나 실패하는지 보려는 것이다. 앱이 쓰는 `check.py`는 Gemini가 2초 안에 500번대로 실패하면 한 번 다시 묻는다.
- `store=False`로 보낸다. SDK의 기본값은 사진과 답을 구글 서버에 저장하는 것이다. 무료 등급의 제품 개선 활용까지 막아 주지는 않는다.
- Gemini로 시작한 까닭은 무료로 재 볼 수 있어서다. 다른 회사 모델과 온디바이스 모델도 같은 사진과 채점으로 견줄 수 있다.
- 이 도구를 앱에서 직접 부르지 않는다. 앱에 API 키를 넣으면 누구나 꺼내 쓸 수 있어, 앱에 붙일 때는 서버를 거친다.

## 휴대폰으로 찍어 보기

맥이 사진을 받아 Gemini에 묻는다. 휴대폰에는 API 키를 넣지 않는다.

```bash
export GEMINI_API_KEY=$(security find-generic-password -s gemini-api-key -w)
.venv/bin/python phone.py --host $(ipconfig getifaddr en0)
```

나온 주소를 같은 와이파이의 휴대폰 브라우저에서 열면 된다.

- 와이파이 구간은 암호화되지 않는다. 공용 와이파이에서는 쓰지 않는다.
- 무료 등급은 1분에 15번까지 받고, 보낸 사진을 구글이 활용할 수 있다.
- `check.py`는 확신 점수 대신 「점자블록에 닿았나」 같은 사실을 묻는다. 확신은 틀린 답에서도 0.95였다.

## 반납 앱이 쓰는 서버

`api/`를 Vercel에 올려 쓴다. 고른 까닭은 [결정 기록](../../docs/decisions.md)에 있다.

| 주소 | 하는 일 |
|---|---|
| `POST /api/judge` | 사진을 받아 Gemini에 묻고, 사진과 답을 비공개로 저장한다 |
| `POST /api/label` | 이용자의 의견과 반납이 어떻게 끝났는지를 저장한다 |
| `POST /api/notice` | 앱이 맡긴 사진의 답을 대신 기다렸다가, 문제가 있으면 애플(아이폰)이나 구글(안드로이드) 푸시로 알린다. 보내는 모양은 [랜딩 문서](../../docs/landing.md#푸시)에 있다 |
| `GET /b/A1234` | QR을 찍은 휴대폰에 앱이 없을 때 보이는 안내 페이지(`public/bike.html`). 번호는 페이지가 주소에서 읽는다 |
| `GET /.well-known/…` | 이 도메인의 `/b/` 링크를 앱으로 열어도 된다고 애플(`api/apple_links.py`)과 구글(`api/android_links.py`)에 답한다 |
| `GET /ops` | 관리 화면. 사진 판정, 계정, AI 시험 |
| `/api/accounts` | 시스템 관리자가 계정을 만들고 역할을 정한다 |
| `/api/tests` | 시스템 관리자가 정답을 아는 사진으로 AI를 시험한다 |
| `GET /api/cleanup` | 30일이 지난 것을 지운다. Vercel이 날마다 부른다 |

### 앱에 보내는 답

`POST /api/judge`의 답이다. 문제가 늘어도 모양은 바뀌지 않고 `issues`에 들어가는 `code`만 늘어난다.

```json
{
  "version": 2,
  "photo": "clear",
  "where": "점자블록 위에 바퀴가 닿아 있습니다",
  "issues": [{"code": "tactile", "family": "place", "stage": "advise"}],
  "seconds": 2.4,
  "error": "",
  "id": "20261230T063000-0a1b2c3d"
}
```

| 이름 | 값 | 읽는 법 |
|---|---|---|
| `photo` | `clear`, `unclear`, `null` | `unclear`는 잘 보이지 않음, `null`은 AI가 답하지 못함. **둘 다 `issues`가 비어 있어도 잘 세운 것이 아니다** |
| `code` | `issues.json`의 이름과 `missing`(사진에 기기 없음) | 모르는 이름이면 `family`에 맞는 기본 안내를 한다 |
| `family` | `place`, `posture`, `photo` | 할 일이 차례로 옮기기, 세우기, 다시 찍기 |
| `stage` | `watch`, `advise` | `watch`는 기록만 하고 이용자에게 알리지 않는다 |

`check`는 `version` 2를 모르는 앱을 위해 함께 보내는 옛 답이다. 새 코드에서는 읽지 않는다.

Vercel에 넣을 값은 `GEMINI_API_KEY`, `APP_TOKEN`, `CRON_SECRET`, `OPS_PASSWORD`다. Gemini 키는 `set-key.sh`가 넣는다. 운영 화면 비밀번호 `OPS_PASSWORD`는 `set-ops-password.sh`가 만들어 넣는다. 애플 푸시 키(`APNS_KEY`, `APNS_KEY_ID`, `APNS_TEAM_ID`)는 `set-push-key.sh`가, 구글 서비스 계정 키 `FCM_ACCOUNT`는 `set-fcm-key.sh`가 넣는다. 없으면 그쪽 푸시만 보내지 않고 나머지는 그대로 돈다. QR 링크에 쓰는 `APNS_TEAM_ID`와 `ANDROID_CERT_SHA256`은 `set-app-links.sh`가 넣는다. 없으면 링크가 앱 대신 안내 페이지를 연다. 저장소(Blob)는 처음부터 비공개로 만든다. 나중에 바꿀 수 없다.

관리 화면에는 아이디 `admin`과 `OPS_PASSWORD`로 들어가 다른 계정을 만든다. AI 시험에 쓸 사진은 `upload_testset.py`로 올린다. 폴더에는 `items.json`(`name`, `sent`, `want`)과, `sent`에 적은 사진이 든 `sent/`가 있어야 한다. `--send`를 붙이지 않으면 장수와 크기만 알려 준다.

휴대폰에는 저장소 맨 위에서 설치한다. 첫 줄은 아이폰에만 필요하다. 안드로이드는 이 컴퓨터의 디버그 키로 서명한다.

```bash
export FLUTTER_XCODE_DEVELOPMENT_TEAM=<애플 개발 팀 번호>
flutter build ios --release -t lib/main_phone.dart \
  --split-debug-info=build/symbols \
  --dart-define=JUDGE_URL=https://<프로젝트>.vercel.app/api/ \
  --dart-define=JUDGE_TOKEN=<APP_TOKEN과 같은 값>
xcrun devicectl device install app --device <휴대폰 번호> \
  build/ios/iphoneos/Runner.app
```

안드로이드는 `ios`를 `apk`로 바꿔 빌드하고 `adb install -r build/app/outputs/flutter-apk/app-release.apk`로 설치한다. `flutter install`은 전에 깔린 앱을 지워 주차 기록이 사라질 수 있으니 쓰지 않는다.

`--split-debug-info`는 디버그 정보를 앱 밖에 둬 앱을 1.5MB 줄인다([까닭](../../docs/decisions.md)). 앱이 멈춘 기록을 읽으려면 그 빌드의 `build/symbols/`가 필요하다. `flutter symbolize`에 넣는다.

시크릿은 앱 파일에서 꺼낼 수 있다. 혼자 시험하는 앱에만 쓰고 나눠 주지 않는다.
