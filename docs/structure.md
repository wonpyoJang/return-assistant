# 코드 구조

레이어가 서로 부르는 방향은 [앱 구조 그림](images/client-architecture.png)에 있다. 반납이 지나는 길만 그려, 잠금 화면 표시(`RideDisplay`)는 넣지 않았다. 그림은 `docs/design/src/client_architecture.py`로 만든다.

| 위치 | 내용 |
|---|---|
| `lib/main.dart` | 웹 데모의 진입점. AI와 서버가 가짜다 |
| `lib/main_phone.dart` | 아이폰과 안드로이드 앱의 진입점. 맨 위 `ProviderScope`에 서버 통신과 기능별 의존성을 넣는다. 서버 주소와 시크릿을 넘겨야 켜진다. [설치 방법](../tool/judge/README.md#반납-앱이-쓰는-서버) |
| `lib/main_design.dart` | 디자인 컴포넌트를 모아 보는 웹 화면의 진입점. 앱과 웹 데모에는 들어가지 않는다 |
| `lib/app/` | 기능을 이어 한 화면으로 묶는 곳. 의존성은 기능마다 `assembly/`의 파일 하나가 고른다. `demo_`로 시작하면 웹 데모만 쓰고, 나머지는 휴대폰 앱이 쓴다. 휴대폰 앱의 주행 화면(`phone_page.dart`), 웹 데모의 휴대폰 그림과 조작판(`demo_page.dart`), 웹 데모의 주행 화면(`demo_ride_page.dart`), 고장 신고 화면(`fault_report_page.dart`), 반납할 곳 찾기 화면(`place_search_page.dart`)과 웹 데모의 가짜 카메라, 디자인 컴포넌트를 모아 보는 화면(`design_page.dart`)과 그 견본. 앱을 껐다 켜도 이어질 주행은 `ride_memory.dart`가 휴대폰에 남기고 `ride_keeper.dart`가 언제 남기고 잠금 화면에 보일지 정한다. 라우트 테이블은 `router.dart`에만, 켤 때의 움직임은 `splash.dart`에, 잡지 못한 오류를 받는 일은 `catch_errors.dart`에 둔다 |
| `lib/core/` | 기능들이 함께 쓰는 것. 실패를 값으로 돌려주는 `result.dart`, 서버 통신 `api_client.dart`, 인터넷이 되는지 알려 주는 `connection/`, 휴대폰 저장소 `prefs_client.dart`, 휴대폰의 SQLite `database_client.dart`, 예상하지 못한 오류의 기록 `error_log.dart`, 겹치지 않는 번호 `random_id.dart`, 카메라를 켜고 찍고 놓는 코드 `camera/`, 기본값을 Flutter 테마로 엮는 `theme.dart`. 기능을 부르지 않는다 |
| `lib/design/` | 화면의 모양. 색, 글자, 간격, 모서리, 움직임의 디자인 토큰(`tokens/`)과 버튼, 배지, 카드 같은 컴포넌트(`components/`), 촬영처럼 여러 화면이 쓰는 레이아웃(`layouts/`)이 있다. 화면은 이 모두를 내보내는 `design.dart`만 부른다. 기능도 문구도 부르지 않는다 |
| `lib/features/` | 기능마다 폴더 하나. 자전거 확인(`bike_check/`), 반납(`return/`), 고장 신고(`fault_report/`), 반납할 곳 찾기(`place_search/`), 주차 점수와 기록(`parking_log/`)이 있다. 다른 기능을 직접 부르지 않고 `lib/app/`에서 잇는다. 안은 아래 네 레이어로 나눈다. 반납으로 설명하지만 다른 기능도 같다 |
| `return/domain/` | 도메인 규칙. 번호로 구별하는 엔티티(`entity/`), 값이 같으면 같은 값 객체(`value_object/`), 여러 값을 보고 정하는 도메인 서비스(`service/`), 구현이 없는 인터페이스(`interface/`)로 나눈다. 인터페이스는 자료를 보관하고 꺼내는 리포지토리(`repository/`)와 외부에 일을 맡기는 포트(`port/`)로 다시 나눈다. 다른 레이어도 Flutter도 부르지 않는다 |
| `return/application/` | 도메인 규칙과 인터페이스를 엮어 한 가지 일을 끝내는 곳. Flutter를 부르지 않는다. 유스케이스는 `use_case/`에 둔다. AI를 4초까지 기다리고 늦은 답을 넘기기(`check_parking.dart`), 반납을 휴대폰에 남기고 서버에 보내기(`submit_return.dart`), 끝내지 못한 반납을 어디서부터 이어 갈지 정하기(`resume_return.dart`)가 있다. 화면 상태와 그것을 바꾸는 notifier는 `state/`에 함께 둔다. 이들이 쓰는 의존성은 `return_parts.dart`의 provider로 받는다. `state`가 `use_case`를 부르고 거꾸로는 부르지 않는다 |
| `return/infrastructure/` | 도메인의 인터페이스를 구현하는 곳. 우리 서버(`server/`), 휴대폰의 기능(`device/`), 주고받는 JSON의 스키마(`dto/`), 아무 데도 부르지 않는 가짜 구현(`fake/`). 폴더끼리는 `dto/`만 함께 쓴다. 우리 서버의 엔드포인트와 스키마는 `server/judge_client.dart` 하나만, 휴대폰에 저장하는 키와 스키마는 `device/draft_client.dart` 하나만 안다. 앱이 다른 회사의 서버를 직접 부르게 되면 `external/`을 만든다. Gemini는 우리 서버가 부른다 |
| `return/ui/` | 상태를 그리는 휴대폰 화면. `return_view.dart`가 상태에 맞는 화면을 고른다. 타는 중(`riding/`), 촬영(`camera/`), 완료(`returned/`), 보내는 중(`sending_view.dart`), 끝나지 않음(`unsent_view.dart`), AI의 답 알림(`answer/`)으로 나누고, 함께 쓰는 조각은 `parts/`에 둔다. 화면 폴더끼리는 서로 부르지 않고 `infrastructure`도 부르지 않는다. `labels.dart`가 도메인의 값을 문구로 바꾼다 |
| `assets/` | 앱에 넣는 글꼴, 그림, 움직임, 소리. 맨 앞 폴더가 주인이고 이름은 `lib/`과 같다. 디자인 시스템이나 여러 기능이 쓰면 `design/`, 한 기능만 쓰면 그 기능(`return/`), 앱을 켤 때 쓰면 `app/`에 둔다. 새 폴더를 만들면 `pubspec.yaml`에도 적는다 |
| `lib/l10n/` | 한국어와 영어 문구. 주인마다 폴더 하나이고 이름은 `lib/features/`와 같다. `merged/`는 `tool/merge_l10n.dart`가 합친 것, `generated/`는 그것으로 만든 Dart 코드다. 둘 다 직접 고치지 않는다. [적는 방법](l10n.md) |
| `android/app/src/main/` | 안드로이드 앱의 권한, 켜질 때의 바탕색, 백업 규칙. `LateNotice.kt`는 늦은 답 알림과 푸시 주소 받기, `Connection.kt`는 통신이 되는지 알리기, `Sound.kt`는 칭찬 소리 내기, `RideNotice.kt`는 잠금 화면과 알림창에 지금 주행 보이기, `MainActivity.kt`는 누른 푸시를 링크처럼 넘기기를 맡는다 |
| `ios/Runner/LateNotice.swift` | 늦은 답 알림과 푸시 주소 받기. `AppDelegate.swift`가 켜고 누른 알림을 링크처럼 넘긴다. `lib/features/return/infrastructure/device/phone_notice.dart`가 부른다 |
| `ios/Runner/Connection.swift` | 통신이 되는지 바뀔 때마다 알리기. `lib/core/connection/phone_connection.dart`가 듣는다 |
| `ios/Runner/Sound.swift` | 칭찬 소리 내기. 안드로이드는 `Sound.kt`. `lib/core/sound/phone_sound.dart`가 부른다 |
| `ios/Runner/RideActivity.swift` | 잠금 화면과 다이내믹 아일랜드에 지금 주행을 띄우고 바꾸기. 안드로이드는 `RideNotice.kt`. `lib/features/return/infrastructure/device/phone_ride_display.dart`가 부른다 |
| `ios/RideWidget/` | 그 주행을 그리는 위젯. 앱과 따로 도는 프로그램이라 앱의 색을 `RideColors.swift`에 다시 적고, 문구는 앱이 적어 보낸다 |
| `ios/Runner/ShutterKeys.swift` | 볼륨 버튼과 카메라 컨트롤로 사진 찍기. 안드로이드는 `ShutterKeys.kt`. `lib/core/camera/shutter_keys.dart`가 듣는다 |
| `test/` | 앱 테스트. 레이어를 넘어 부르면 `architecture_test.dart`가 막는다. `screens.dart`와 `korean_app.dart`는 테스트가 함께 쓰는 도우미다 |
| `tool/merge_l10n.dart` | 나눠 적은 문구를 합치고 잘못을 찾는 도구 |
| `tool/perf/` | 화면을 저절로 돌리며 장면마다 걸린 시간을 재는 앱. [재는 방법](performance.md) |
| `tool/judge/` | AI를 재 보는 도구, 앱이 쓰는 판정 서버, 관리 화면. [자세히](../tool/judge/README.md) |
| `docs/` | [요구사항](requirements.md), [반납 흐름](return-flow.md), [출시 계획](rollout.md), [결정 기록](decisions.md), [라이브러리 기록](dependencies.md), [용어 사전](glossary.md), [문구 적는 방법](l10n.md), [링크와 푸시로 화면 열기](landing.md), [타임아웃](time-limits.md), [나쁜 통신에서의 동작](bad-network.md), [오류 기록 꺼내기](error-log.md), [성능](performance.md), [정확도](accuracy.md), [디자인 시스템 명세](design/system.md), [그림 명세](design/pictures.md), [스플래시 명세](design/splash.md), 일하는 방법(`guides/`), 원칙(`principles/`) |

## 창과 휴대폰에 맞추는 구조

화면은 기기 이름이 아니라 창의 크기, 접은 모양, 글자 크기로 배치를 고른다. 접는 휴대폰, 태블릿, 화면 나누기를 같은 코드로 다루기 위해서다.

![창과 휴대폰에 맞추는 구조. 화면은 design/의 레이아웃에 배치를 맡기고, 레이아웃과 화면은 design/의 공통 기준에 창과 설정을 묻는다. 옆 버튼과 설정 열기처럼 휴대폰마다 다른 기능은 core/에서 Swift와 Kotlin을 부른다. 촬영은 창에 따라 셔터의 자리를 옮기고, 주행은 넓은 창에서 지도와 요금을 나란히 둔다.](images/adaptive-ui.png)

| 고칠 것 | 볼 곳 |
|---|---|
| 넓은 창, 낮은 창, 반 접은 창의 기준 | `lib/design/tokens/window.dart` |
| 큰 글자의 기준 | `lib/design/components/large_text.dart` |
| 밝기와 「대비 증가」에 쓰는 색 | `lib/design/tokens/colors.dart` |
| 옆 버튼, 설정 열기 | `lib/core/camera/`와 짝이 되는 Swift, Kotlin |
| 세로로 고정하는 기준 | `ios/Runner/Info.plist`, `MainActivity.kt` |
| 설정에서 고르는 앱 언어 | `ios/Runner/언어.lproj/`, `android/app/src/main/res/xml/locales_config.xml` |

공통 기준을 거치지 않고 창이나 운영체제를 직접 보는 곳도 있다. 칭찬 그림의 크기(`praise.dart`), 아이폰의 카메라 그림 방향(`device_camera.dart`), 장소 찾기의 머리줄(`search_header.dart`), 화면 넘기기(`screen_slide.dart`)다.

까닭은 [결정 기록](decisions.md)에 있다. 그림은 `docs/design/src/adaptive_ui.py`로 만든다.
