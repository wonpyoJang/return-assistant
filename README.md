# AI 반납 도우미

공유자전거 및 공유킥보드 반납 시 주차가 적절한지 판단하는 기능입니다.

[소개 페이지](https://ai-return-assistant.vercel.app)에서 실제로 쓰는 모습을 볼 수 있습니다.

## 풀려는 문제

AI가 사진을 통해 반납의 적절성을 판단할 수 있다면, 이용자에게 빠른 피드백을 주고 교정을 유도해 선의의 이용자가 의도치 않게 과태료를 납부하는 것을 방지하고 보행자는 쾌적한 보행을 할 수 있다.

## 어떻게 동작하나

1. 이용자가 세워 둔 기기를 찍는다.
2. AI가 점자블록, 횡단보도, 차도를 막았는지와 쓰러졌는지를 본다.
3. 문제가 있으면 어떻게 고칠지 알려 주고, 없으면 반납을 마친다.

AI가 4초 안에 답하지 못하거나 고장 나도 반납은 끝난다.

## 무엇으로 만들었나

| 부분 | 기술 | 위치 |
|---|---|---|
| 앱 (iOS, 안드로이드, 웹 데모) | Flutter, Riverpod, go_router | `lib/` |
| 판정 서버와 관리 화면 | Python, Vercel, Gemini | `tool/judge/` |

혼자 만든 포트폴리오다. 대여와 결제는 가짜이고, 웹 데모는 AI의 답도 가짜다.

## 앱 구조

화면과 규칙은 `domain/`의 약속만 알고, 서버와 기기 부품은 바깥에서 갈아 끼운다.

![앱 구조. 반납과 주차 기록 기능이 ui, application, domain, infrastructure 네 층을 똑같이 쓰고, app에서만 만난다. 앱은 판정 서버를 거쳐 Gemini에 묻고, AI가 늦거나 고장 나도 반납은 끝난다.](docs/images/client-architecture.png)

## 실행

```bash
flutter run -d chrome    # 웹 데모
flutter test
```

휴대폰에 설치하는 방법은 [판정 서버 안내](tool/judge/README.md#반납-앱이-쓰는-서버)에 있다.

## 더 읽을 것

| 문서 | 내용 |
|---|---|
| [요구사항](docs/requirements.md) | 지켜야 할 것과 그 값 |
| [반납 흐름](docs/return-flow.md) | 화면이 바뀌는 순서, 누가 무엇을 정하는지, 잘못될 때 |
| [코드 구조](docs/structure.md) | 폴더마다 맡은 일 |
| [결정 기록](docs/decisions.md) | 무엇과 견주어 골랐는지 |
| [출시 계획](docs/rollout.md) | 단계, 되돌리는 기준, 먼저 확인할 질문 |
| [작업 안내](AGENTS.md) | 고치기 전에 읽는 글. 테스트하는 법과 나머지 문서 |
