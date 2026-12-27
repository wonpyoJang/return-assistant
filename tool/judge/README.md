# 사진 판정 재 보기

Claude가 주차 사진을 얼마나 맞히고 얼마나 빨리 답하는지 잰다. 앱에 붙이기 전에 확신 기준(지금 0.9)과 제한 시간(지금 4초)을 정할 근거를 얻으려는 도구다.

## 사진 준비

`photos/` 아래 정답 이름의 폴더에 넣는다. 아이폰 사진(HEIC)도 된다.

| 폴더 | 넣을 사진 |
|---|---|
| `ok` | 잘 세운 자전거. 점자블록이 옆에 보이는 것도 섞는다 |
| `tactile_paving` | 점자블록을 막은 자전거 |
| `crosswalk` | 횡단보도를 막은 자전거 |
| `unclear` | 어둡거나 흐리거나 잘린 사진 |

**얼굴, 차량 번호, 집 주변이 나온 사진은 넣지 않는다.** 보내기 전에 촬영 위치 같은 부가 정보는 지우지만, 사진에 찍힌 모습은 그대로 나간다. 사진과 결과는 Git에 올라가지 않는다.

## 실행

```bash
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/python -m unittest              # 비용 없음
.venv/bin/python evaluate.py              # 사진 수만 확인, 비용 없음
.venv/bin/python evaluate.py --send --limit 1   # 정답별 1장씩 보냄
.venv/bin/python evaluate.py --send       # 모두 보냄
```

로그인: `ant auth login   # or set ANTHROPIC_API_KEY, ant CLI: https://platform.claude.com/docs/en/cli-sdks-libraries/cli/quickstart`

기본 모델은 `claude-opus-5-6`이고 `--model`로 바꾼다. 이 모델은 보낸 자료를 30일 보관하는 조건으로 쓸 수 있다.

## 결과 읽는 법

- **잘 세웠는데 막음:** 가장 피해야 할 실수다. 출시 조건은 2% 이하(가정).
- **잘못 세운 것을 찾음:** 문제 종류까지 맞힌 것만 센다.
- 4초를 넘긴 답은 앱이 기다리지 않으므로 막지 않은 것으로 센다.

사진 30장으로는 흐름과 큰 실수만 볼 수 있다. 잘 세운 사진 150장에서 한 번도 틀리지 않아야 「2% 이하」라고 95% 확신으로 말할 수 있다.

AI가 적은 확신 0.9는 90% 맞는다는 보장이 아니다. 그래서 기준마다 실제로 틀린 수를 함께 본다.

## 정한 것

- 답을 거절당하거나 오류가 나면 다른 모델로 다시 묻지 않는다. 앱도 「답 없음」으로 통과시키고, 섞으면 한 모델의 성능을 잴 수 없다.
- 이 도구를 앱에서 직접 부르지 않는다. 앱에 API 키를 넣으면 누구나 꺼내 쓸 수 있어, 앱에 붙일 때는 서버를 거친다.
