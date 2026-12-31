# 용어 사전

같은 것을 같은 이름으로 부르기 위한 표다. 새 이름을 만들기 전에 여기부터 본다. 앱과 서버의 이름이 어긋나거나 여기에 빠지면 `test/shared_names_test.dart`가 실패한다.

## 반납

| 말 | 뜻 | 코드 |
|---|---|---|
| 반납 | 「주행 종료하기」를 누른 때부터 영수증을 받을 때까지. 번호 하나에 결제도 한 번이다 | `ReturnDraft`, `returnId` |
| 요금 멈춤 | 반납을 누른 뒤 3분까지 요금을 세지 않는 것 | `holdLimit` |
| 판정 | AI가 사진을 보고 낸 답. 이용자를 막을지는 정하지 않는다 | `Verdict` |
| 결정 | 판정을 보고 통과시킬지 옮겨 달라고 할지 정한 것 | `Decision`, `ReturnPolicy` |
| 주차 확인 | 사진을 판정에 보내고 제때 온 답으로 결정까지 내리는 일 | `CheckParking` |
| 반납 보내기 | 기기에 남기고, 서버에 보내고, 받으면 지우기까지의 일 | `SubmitReturn` |
| 통신 상태 | 휴대폰이 알려 준, 지금 인터넷이 되는지. 미리 알리고 재시도를 앞당기는 데만 쓰고 요청을 막지 않는다 | `isOnlineProvider`, `Connection` |
| 이어 가기 | 앱을 켤 때 끝내지 못한 반납을 보낼지, 다시 찍을지, 그만둘지 정하는 일 | `ResumeReturn` |
| 맡기기 | 4초가 지난 사진의 답을 서버가 대신 기다렸다가 푸시로 알리게 하는 것 | `LateNotice.entrust` |
| 보관 | 끝내지 못한 반납을 휴대폰에 두고 앱을 켤 때 이어 가는 것 | `DraftRepository` |
| 의견 | AI의 답이 맞았는지 시험하는 사람이 고른 것 | `AnswerFeedback` |
| 영수증 | 서버가 정한 이용 시간, 할인, 내는 요금 | `Receipt` |

「판정」은 관리 화면에서 뜻이 다르다. 거기서는 운영팀이 사진을 보고 낸 정답(`VERDICTS`)이다. 섞어 쓸 때는 「AI 판정」과 「운영팀 판정」으로 적는다.

## 자전거 확인

| 말 | 뜻 | 코드 |
|---|---|---|
| 자전거 확인 | QR로 연 자전거가 눈앞의 것이 맞는지 보여 주는 일. 대여는 이용자가 눌러야 시작한다 | `BikeCheckView` |
| 자전거 번호 | 자전거에 적힌 글자. 영어 대문자 하나와 숫자 네 개로 지어냈다 | `BikeNumber` |
| 자전거 링크 | 자전거의 QR에 적힌 주소. 화면만 열고 대여하지 않는다 | `AppPaths.bikes` |
| 먼저 반납하기 | 하던 주행이 있어 다른 자전거로 넘어가지 못한다고 알리는 창 | `tellToReturnFirst` |

「주차 확인」과 다르다. 자전거 확인은 타기 전에, 주차 확인은 반납할 때 한다.

## 앱 밖에서 열기

| 말 | 뜻 | 코드 |
|---|---|---|
| 랜딩 | 링크나 푸시로 열 수 있는 화면과 거기에 필요한 값. 주소의 모양은 [랜딩 문서](landing.md)에 있다 | `Landing` |

## 반납할 곳 찾기

| 말 | 뜻 | 코드 |
|---|---|---|
| 반납할 곳 | 자전거를 세우고 반납할 수 있는 곳. 지금은 지어낸 자료다 | `ReturnPlace` |
| 최근에 찾은 말 | 찾아서 고른 말. 다섯 개까지 기기에만 둔다 | `RecentWords` |
| 고른 곳 | 이번 주행에서 반납하려고 고른 곳. 새로 타면 비운다 | `chosenPlaceProvider` |

## 주차 기록

| 말 | 뜻 | 코드 |
|---|---|---|
| 주차 기록 | 끝난 반납 하나의 시각, 이용 시간, 요금과 어긴 규칙. 사진과 위치는 없다 | `ParkingRecord`, `ParkingLog` |
| 주차 규칙 | 점수를 이루는 네 가지. 점자블록 40, 횡단보도 30, 차도 20, 똑바로 10 | `ParkingRule` |
| 주차 점수 | 지킨 규칙의 점수를 더한 것. 한 번의 반납에 하나다 | `ParkingRecord.score` |
| 점수 없음 | AI가 확인하지 못한 반납. 0점과 다르고 평균에서 뺀다 | `score`가 null |
| 내 주차 점수 | 점수가 있는 최근 10번의 평균 | `ParkingLog.myScore` |
| 이번 주차 | 방금 끝난 반납의 기록. 가장 새 기록이 아니라 반납 번호로 찾는다 | `latestParkingProvider` |
| 확인된 문제 | 규칙이 믿기로 한 답에서 보인 문제 모두. 이용자에게는 그중 하나만 알린다 | `ReturnPolicy.confirmedIssues` |

기록은 이용자가 보려고 남기는 것이고, 「보관」은 끝내지 못한 반납을 이어 가려고 남기는 것이다.

## 고장 신고

| 말 | 뜻 | 코드 |
|---|---|---|
| 고장 신고 | 타다가 발견한 고장을 알리는 글. 번호 하나에 신고도 하나다 | `FaultReport` |
| 고장 난 곳 | 이용자가 고르는 여섯 가지. 여럿 고를 수 있다 | `FaultPart` |
| 위험한 고장 | 타면 넘어지거나 멈추지 못할 수 있는 고장. 주행을 끝내라고 권한다 | `FaultPart.unsafe`, `shouldStopRiding` |

주차 문제(`ParkingIssue`)와 다르다. 주차 문제는 세운 모습을 AI가 보고, 고장은 기기의 상태를 이용자가 고른다.

## 주차 문제

한 가지를 곳마다 다르게 부른다. 이미 저장된 자료가 있어 서버의 이름은 바꾸지 않고, 바꾸는 곳을 하나씩만 둔다.

| 말 | 앱 `ParkingIssue` | AI의 답 `Check` | 운영팀 판정, 시험 정답 |
|---|---|---|---|
| 점자블록 | `tactilePaving` | `on_tactile` | `tactile` |
| 횡단보도 | `crosswalk` | `blocks_crosswalk` | `crosswalk` |
| 차도 | `road` | `on_road` | `road` |
| 쓰러짐 | `fallen` | `fallen` | `fallen` |
| 기기 없음 | `noVehicle` | `vehicle`이 거짓 | `missing` |
| 앱이 모르는 문제 | `otherPlace`, `otherPosture`, `otherPhoto` | | 서버의 이름 그대로 |

- AI의 답을 앱 이름으로 바꾸는 곳: `lib/features/return/infrastructure/dto/judge_dto.dart`의 `JudgeIssueDto.toIssue`
- 서버가 알아보는 문제의 목록: `tool/judge/issues.json`. 이름, 순서, 할 일, 조치 기한을 서버와 관리 화면이 여기서만 읽는다.
- 처음 네 문제는 `Check`에 따로 칸(`field`)이 있고, 그 뒤에 더한 문제는 AI가 `also` 목록에 이름을 적는다. 묻는 말은 `issues.json`의 `ask`다.
- 앱 이름과 서버의 이름을 잇는 곳: `ParkingIssue.code`
- 묶음(`IssueFamily`)은 이용자가 할 일로 나눈다. `place`는 옮기기, `posture`는 세우기, `photo`는 다시 찍기다. 앱이 모르는 문제는 묶음에 맞는 기본 안내를 한다.
- 단계는 `watch`(기록만)와 `advise`(이용자에게 알림)다. 앱의 출시 단계 `RolloutStage`와 다르다.
- 지금 `watch`인 문제: 지나갈 길 `path`, 출입문 `entrance`, 차 드나드는 길 `driveway`, 경사로와 승강기 앞 `ramp`, 지하철역 출입구 `station`, 정류장 `bus_stop`, 자전거도로 `bike_lane`, 소방시설 `hydrant`
- `tactile_paving`은 옛 채점 도구 `tool/judge/judge.py`, `score.py`에 남은 이름이고, `upload_testset.py`가 `tactile`로 바꾼다. 새 코드에 쓰지 않는다.

## 확인 까닭

반납은 끝났지만 잘 세웠다고 말할 수 없는 까닭이다. `shadow`와 `watched` 말고는 사람이 다시 본다. 앱의 `ReviewReason`과 서버의 `RESULTS`가 같은 이름을 쓴다.

| 이름 | 뜻 |
|---|---|
| `noAnswer` | AI가 제때 답하지 못했다 |
| `unsure` | AI가 확신하지 못했다 |
| `shadow` | 섀도 모드라 이용자에게 알리지 않았다 |
| `watched` | `watch` 문제만 보였다. 틀릴 수 있어 알리지 않고, 칭찬도 하지 않는다 |
| `skipped` | 안내를 받고 그대로 반납했다 |
| `stillBlocked` | 다시 찍어도 같은 문제였다 |

까닭이 없으면 앱은 `passed`로 알린다.

## 기술 용어

문서와 주석은 실무에서 쓰는 말로 적는다. 이용자가 보는 문구에는 쓰지 않는다.

| 쓰는 말 | 뜻 | 풀어 쓰던 말 |
|---|---|---|
| 섀도 모드(shadow mode) | AI가 판정하고 기록하지만 이용자에게 알리지 않는 단계 | 몰래 판정 |
| 멱등성(idempotency) | 같은 요청을 여러 번 보내도 결과가 한 번과 같은 것. 반납 번호가 멱등성 키다 | 여러 번 보내도 한 번 |
| 재시도(retry) | 실패한 요청을 다시 보내는 것 | 다시 보내기 |
| 백오프(backoff) | 재시도 사이의 간격을 늘려 가는 것 | 쉬는 시간 |
| 타임아웃(timeout) | 답을 기다리는 최대 시간 | 시간 한도 |
| 레이어(layer) | `ui`, `application`, `domain`, `infrastructure`처럼 맡은 일로 나눈 것 | 층 |
| 의존성(dependency) | 클래스가 밖에서 받아 쓰는 객체. 외부 라이브러리는 「라이브러리」나 「패키지」로 적는다 | 부품 |
| 컴포넌트(component) | 버튼, 배지처럼 여러 화면이 쓰는 디자인 요소 | 부품 |
| 조립(composition) | 진짜와 가짜 구현 가운데 쓸 것을 골라 의존성으로 넣는 일. `lib/app/assembly/`가 한다 | |
| 진입점(entry point) | 앱이 시작하는 `main` 파일 | 시작점 |
| 토큰(JWT) | 애플과 구글의 푸시 서버에 우리 서버임을 보이는 서명된 값. 디자인 토큰과 다르다 | 증표 |
