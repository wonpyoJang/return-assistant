# 작업 안내

AI 반납 도우미를 고치는 사람과 AI 에이전트가 먼저 읽는 글이다. 무엇을 왜 만드는지는 [README.md](README.md)에 있다.

## 이 저장소에서 꼭 지킬 것

- **AI 때문에 반납을 못 하는 사람은 없어야 한다.** AI가 늦거나 틀리거나 고장 나도 반납은 끝난다.
- 이용자를 막을지는 `ReturnPolicy`만 정한다. AI는 판단 재료만 준다.
- 같은 반납은 여러 번 보내도 결제가 한 번이다.
- AI와 서버는 가짜이고 수치는 가정이다. 실제인 것처럼 적지 않는다.

## 늘 지키는 원칙

| 원칙 | 핵심 | 원문 |
|---|---|---|
| 검토할 수 있는 PR | PR 하나에 목적 하나. 실질 변경 100~200줄 권장, 상태 전이와 요금은 더 작게 | [01](docs/principles/01-reviewable-pr.md) |
| 꾸준히 가꾸기 | 지금 일과 이어진 것만 작게 고친다. 무관한 문제는 PR 글에 후보로 적는다 | [02](docs/principles/02-software-gardening.md) |
| 스스로 진행하기 | 되돌릴 수 있고 위험이 낮으면 묻지 않고 실행하고 검증한다 | [06](docs/principles/06-autonomous-policy.md) |
| 외부 라이브러리 | 있는 것으로 먼저 풀어 본다. 더하면 까닭과 확인 결과를 [기록](docs/dependencies.md)한다 | [09](docs/principles/09-dependencies.md) |
| 네이티브 코드 | Flutter와 기존 플러그인으로 안 될 때만 쓴다 | [10](docs/principles/10-native-code.md) |

**머지, 배포, 저장소 공개는 사람이 정한다.** 에이전트는 PR을 올리는 데까지 한다.

## 확인하는 법

```bash
flutter analyze
flutter test
flutter test --platform chrome
```

- 셋 다 통과해야 PR을 올린다. 브라우저에서만 실패한 적이 있어 마지막 줄도 빼지 않는다.
- 버그는 실패하는 테스트로 먼저 재현한 뒤 고친다.
- 화면을 바꾸면 브라우저에서 직접 눌러 본다. 돌리지 못한 확인은 PR에 적는다.

## 코드 모양

- 한 줄은 80자 안쪽, 정리는 `dart format`.
- 주석은 코드만 봐서는 알 수 없는 까닭만 적는다.
- 시각은 `clock.now()`로 읽는다. 테스트에서 시간을 움직일 수 있어야 한다.
