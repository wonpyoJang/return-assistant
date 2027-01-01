# 작업 안내

AI 반납 도우미를 고치는 사람과 AI 에이전트가 먼저 읽는 글이다. 무엇을 왜 만드는지는 [README.md](README.md)에, 요구사항은 [docs/requirements.md](docs/requirements.md)에 있다. README에는 처음 온 개발자를 위한 소개만 두고, 자세한 내용은 `docs/`에 적는다.

## 이 저장소에서 꼭 지킬 것

- **AI 때문에 반납을 못 하는 사람은 없어야 한다.** AI가 늦거나 틀리거나 고장 나도 반납은 끝난다.
- 이용자를 막을지는 `ReturnPolicy`만 정한다. AI는 판단 재료만 준다.
- 같은 반납은 여러 번 보내도 결제가 한 번이다(멱등).
- 홈, 지도 같은 기능이 더 붙는 **큰 앱을 가정**하고 구조를 정한다. 없는 기능을 미리 만들지는 않는다.
- 웹 데모의 AI와 서버는 가짜이고 수치는 가정이다. 아이폰용 화면에서도 카메라, AI 판정, 알림만 진짜다. 가짜를 실제인 것처럼 적지 않는다.

## 일하는 순서

| 단계 | 다음으로 넘어가는 조건 | 자세히 |
|---|---|---|
| 1. 지시 읽기 | 목표, 제약, 완료 조건, 확인 방법을 말할 수 있다 | [지시](docs/guides/prompt.md) |
| 2. 자료 읽기 | 고칠 코드와 그 테스트, 지금 동작을 확인했다 | [자료](docs/guides/context.md) |
| 3. 계획 | 작업을 따로 확인할 수 있는 단위로 나눴다 | [여러 작업](docs/guides/graph.md) |
| 4. 실행 | 허용된 범위 안에서 한 단위를 끝냈다 | [권한과 경계](docs/guides/harness.md) |
| 5. 검증과 판단 | 완료, 다시 하기, 사람에게 넘기기 중 하나를 근거와 함께 골랐다 | [반복](docs/guides/loop.md) |

한두 줄 고치는 일은 1~3단계를 머릿속으로 해도 된다. 5단계는 빼지 않는다. 자세한 문서는 그 단계에서 막히거나 판단이 필요할 때 연다.

어느 단계에서나 지킨다.

- 확인한 사실, 추측, 아직 확인하지 못한 것을 나눠 적는다.
- 실패와 돌리지 못한 확인을 숨기지 않는다. 까닭도 적는다.
- 빠르기보다 안전, 정확함, 나중에 따라가 볼 수 있음을 앞에 둔다.
- 규칙끼리 부딪치면 이 파일, `docs/guides/`, `docs/principles/` 순서로 따르고, 부딪친 곳을 보고한다.

## 늘 지키는 원칙

| 원칙 | 핵심 | 원문 |
|---|---|---|
| 검토할 수 있는 PR | PR 하나에 목적 하나. 실질 변경 100~200줄 권장, 상태 전이와 요금은 더 작게 | [01](docs/principles/01-reviewable-pr.md) |
| 꾸준히 가꾸기 | 지금 일과 이어진 것만 작게 고친다. 무관한 문제는 PR 글에 후보로 적는다 | [02](docs/principles/02-software-gardening.md) |
| 스스로 진행하기 | 되돌릴 수 있고 위험이 낮으면 묻지 않고 실행하고 검증한다 | [06](docs/principles/06-autonomous-policy.md) |
| 외부 라이브러리 | 있는 것으로 먼저 풀어 본다. 더하면 까닭과 확인 결과를 [기록](docs/dependencies.md)한다 | [09](docs/principles/09-dependencies.md) |
| 네이티브 코드 | Flutter와 기존 플러그인으로 안 될 때만 쓴다 | [10](docs/principles/10-native-code.md) |
| 다국어화 | 이용자가 읽는 문구는 번역 리소스에 둔다. 도메인은 문장 대신 코드와 값을 준다 | [12](docs/principles/12-localization.md) |
| 모바일 화면 | 로직과 디자인 토큰은 함께 쓰고, iOS와 안드로이드의 관습은 각각 따른다 | [13](docs/principles/13-mobile-platform-ui.md) |
| 디자인과 코딩 협업 | 승인된 디자인 명세를 구현의 약속으로 삼고, 다르게 만들면 차이와 까닭을 적는다. 인계와 최종 보고는 정해진 항목으로 한다 | [14](docs/principles/14-agent-collaboration.md) |
| 비용 | 지금 요구를 채우는 가장 단순한 설계를 고른다. 만들고, 확인하고, 운영하고, 고치는 비용을 함께 본다. 보안, 접근성, 테스트는 줄이지 않는다 | [15](docs/principles/15-cost.md) |
| 컴퓨팅 자원 | 필요 없는 계산, 조회, 전송부터 없앤다. 전후를 재지 않았으면 빨라졌다고 적지 않는다 | [16](docs/principles/16-computing-resources.md) |
| 응답 속도와 처리량 | 가장 큰 병목을 재서 찾고 그것부터 고친다. 대기열, 동시 실행, 재시도에는 한도를 둔다 | [17](docs/principles/17-latency-throughput.md) |
| 애니메이션 | 목적이 있는 움직임만 쓴다. 휴대폰의 「동작 줄이기」를 따르고, 움직임으로만 알리지 않는다 | [18](docs/principles/18-animation.md) |
| 도메인 규칙 | 업무 규칙은 그 기능의 `domain/`에 한 번만 적고, 같은 것은 같은 이름으로 부른다. 필요한 만큼만 나눈다 | [19](docs/principles/19-ddd.md) |
| 파일 설명 | 이름만으로 알 수 없는 책임과 제약만 적는다. 어디에 무엇이 있는지는 [코드 구조](docs/structure.md)에 두고, 파일의 책임이 바뀌면 함께 고친다 | [20](docs/principles/20-file-roles.md) |
| 사용 경험 | 적은 노력으로 목적을 이루게 한다. 오래 머물게 하거나 그만두기 어렵게 만들지 않는다. 좋아졌다고 적으려면 잰다 | [21](docs/principles/21-ux.md) |
| import 경로 | `package:return_assistant/`가 기본이다. 상대 경로는 같은 폴더나 바로 곁 파일에만 쓴다. 새 파일과 고치는 import부터 맞추고 한꺼번에 바꾸지 않는다. 앱과 기능은 디자인을 `design/design.dart` 하나로 부른다 | [22](docs/principles/22-imports.md) |

**이름 짓기:** 새 이름을 만들기 전에 [용어 사전](docs/glossary.md)을 본다. 뜻이 다른 두 가지를 한 이름으로 부르지 않는다. 기술 용어는 실무에서 쓰는 말로 적는다. 앱과 서버가 함께 쓰는 이름이 어긋나면 `test/shared_names_test.dart`가 막는다.

**다국어화 상태:** 앱은 한국어와 영어를 지원한다. 문구는 `lib/l10n/주인/`의 두 언어 파일에 함께 적고 합친다. `lib/l10n/merged/`는 만들어지는 파일이라 고치지 않는다([적는 방법](docs/l10n.md)). 관리 화면 `tool/judge/`에는 한국어가 바로 적혀 있다. 지키지 못한 규칙은 PR에 적는다.

**모바일 화면 상태:** 아이폰과 안드로이드가 같은 진입점 `lib/main_phone.dart`를 쓴다. 안드로이드는 실제 휴대폰에서 아직 보지 않았다. 색, 글자, 간격, 모서리의 값은 `lib/design/tokens/`에서만 정하고([명세](docs/design/system.md)), 화면은 휴대폰의 밝기를 따른다. 확인하지 못한 플랫폼과 항목은 PR에 「미검증」으로 적는다.

**머지, 배포, 저장소 공개는 사람이 정한다.** 에이전트는 PR을 올리는 데까지 한다.

## 확인하는 법

```bash
flutter analyze
flutter test
flutter test --platform chrome
```

판정 서버를 고치면 `tool/judge/`에서 `.venv/bin/python -m unittest`도 돌린다([준비](tool/judge/README.md#실행)).

- PR을 올리면 GitHub에서도 같은 확인이 돈다. 번역이 빠지거나, 합치지 않았거나, 다른 기능의 문구를 쓰거나, 문구를 코드에 바로 적으면 `test/l10n_resources_test.dart`가 막는다.
- 모두 통과해야 PR을 올린다. 브라우저에서만 실패한 적이 있어 마지막 줄도 빼지 않는다.
- 버그는 실패하는 테스트로 먼저 재현한 뒤 고친다.
- 레이어나 [앱 구조 그림](docs/images/client-architecture.png)에 나온 구성 요소를 바꾸면 같은 PR에서 그림도 고친다. `docs/design/src/client_architecture.py`를 고쳐 돌리면 새로 나온다(맥과 크롬 필요). 창 크기나 휴대폰에 맞추는 방법을 바꾸면 [그 그림](docs/images/adaptive-ui.png)도 `adaptive_ui.py`로 고친다. 저절로 막아 주는 테스트는 없다.
- 화면을 바꾸면 브라우저에서 직접 눌러 본다. 돌리지 못한 확인은 PR에 적는다.

## 코드 모양

- 한 줄은 80자 안쪽, 정리는 `dart format`.
- 화면 조각은 `Widget`을 돌려주는 함수가 아니라 위젯 클래스로 나눈다. `builder`처럼 Flutter가 함수를 받는 곳은 괜찮다.
- 주석은 코드만 봐서는 알 수 없는 까닭만 적는다.
- 시각은 `clock.now()`로 읽는다. 테스트에서 시간을 움직일 수 있어야 한다.
