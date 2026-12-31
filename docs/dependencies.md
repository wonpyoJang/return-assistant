# 외부 라이브러리 기록

## sqflite 2.4.8, sqflite_common_ffi 2.4.8 (2026-12-30)

- **목적:** 주차 기록을 휴대폰에 남기고, 한 줄만 고치거나 지운다. `sqflite_common_ffi`는 같은 SQL을 맥과 CI의 시험에서 돌리는 데만 쓴다.
- **비교한 대안**
  - 이미 쓰는 `shared_preferences`: 한 건을 고칠 때마다 목록을 통째로 다시 쓴다. 쓰다가 끊기면 모두 잃는다.
  - `drift`: 코드 생성 도구가 함께 들어온다. 표 하나에는 크다.
  - `sqlite3`만 쓰기: 앱에 SQLite를 따로 넣어야 한다. `sqflite`는 휴대폰에 있는 것을 쓴다.
- **라이선스와 보안:** `sqflite` 계열은 BSD-2, `synchronized`와 `sqlite3`은 MIT, 나머지는 BSD-3이다. 2026-12-30에 새로 들어온 15개를 모두 OSV에서 조회했고 설치된 버전에 알려진 취약점은 없었다.
- **함께 들어온 것:** 앱에는 `sqflite_android`, `sqflite_common`, `sqflite_darwin`, `sqflite_platform_interface`, `synchronized`. 시험에는 `sqlite3`과 그것을 준비하는 `code_assets`, `glob`, `hooks`, `native_toolchain_c`, `pub_semver`, `record_use`, `yaml`. 기존 패키지의 버전은 바뀌지 않았다.
- **내려받지 않게 한 것:** `sqlite3`은 그대로 두면 빌드할 때 GitHub에서 바이너리를 받는다. `pubspec.yaml`의 `hooks`에서 컴퓨터에 있는 SQLite를 쓰게 했다.
- **실패할 때:** 파일을 열거나 쓰지 못하면 기록만 남지 않고 반납은 끝난다.
- **미확인:** 진짜 휴대폰에서의 저장, 앱 크기가 얼마나 늘었는지.
- **빼는 방법:** `lib/core/database_client.dart`에서만 부른다. SQL은 `parking_log_client.dart`에 있다.

## firebase-messaging 26.0.3, google-services 4.6.0 (2026-12-30)

- **목적:** 앱이 꺼진 안드로이드에도 늦은 답을 알린다. 구글이 앱마다 주는 푸시 주소를 받고, 온 푸시를 알림창에 띄운다. 안드로이드 앱에만 들어가고 아이폰은 그대로 애플에 바로 보낸다.
- **비교한 대안**
  - Flutter의 `firebase_messaging`: 두 휴대폰을 함께 다루지만 아이폰에도 Firebase가 들어온다. 이미 도는 애플 푸시를 옮겨야 한다. 우리가 쓰는 것은 주소 받기 하나라 네이티브 라이브러리를 바로 부른다.
  - 라이브러리 없이: 구글이 푸시 주소를 받는 다른 공식 방법을 찾지 못했다.
- **주소의 종류:** 새 방식인 설치 번호(FID)를 쓴다. 옛 방식의 `getToken`은 구글이 쓰지 말라고 표시했다.
- **개인정보:** 라이브러리가 켜지자마자 구글에 휴대폰을 알리지 않게 껐다. 반납 사진을 보낼 때 처음 알린다.
- **라이선스와 보안:** firebase-messaging은 Apache-2.0이다. 2026-12-30에 OSV에서 firebase-messaging과 그것이 바로 부르는 패키지를 조회했고 알려진 취약점은 없었다.
- **함께 들어온 것:** Firebase와 Google Play 서비스의 패키지. 권한은 네트워크 상태 보기, 휴대폰 깨우기, 푸시 받기가 늘었다. 광고 식별자 권한은 없다.
- **실패할 때:** `google-services.json`이 없거나 구글 서비스가 없는 휴대폰이면 푸시만 빠지고 앱이 스스로 띄우는 알림은 남는다.
- **미확인:** 진짜 푸시가 오는지, 앱 크기가 얼마나 늘었는지.
- **빼는 방법:** `LateNotice.kt`의 `register`와 `pushAddress`, `build.gradle.kts`와 `settings.gradle.kts`의 줄, `AndroidManifest.xml`의 `firebase` 설정을 지운다.

## flutter_riverpod, riverpod 3.5.0 (2026-12-29)

- **목적:** 상태와 의존성을 한 방식으로 만들고 바꿔 끼운다. 까닭은 [결정 기록](decisions.md)에 있다.
- **비교한 대안**
  - `bloc` 그대로 쓰기: 잘 돌고 있었다. 다만 의존성을 넘기는 일은 따로 풀어야 한다.
  - `get_it`: 의존성만 다루고 상태 관리는 따로 남는다.
- **라이선스와 보안:** `flutter_riverpod`, `riverpod`, `state_notifier`, `uuid`는 MIT, 나머지는 BSD-3이다. 2026-12-29에 아홉 개를 모두 OSV에서 조회했고 설치된 버전에 알려진 취약점은 없었다.
- **함께 들어온 것:** `crypto`, `cupertino_ui`, `fixnum`, `listen`, `material_ui`, `state_notifier`, `uuid`. 기존 패키지의 버전은 바뀌지 않았다. `material_ui`는 앱이 직접 쓰지 않는다.
- **올릴 때:** 3.5.0의 `invalidate`는 변경 기록과 달리 `Notifier` 객체를 다시 쓴다. `ReturnNotifier`가 여기에 맞춰져 있다. 「새로 타면」으로 시작하는 테스트가 지킨다.
- **실패할 때:** 의존성을 넣지 않으면 `StateError`가 무엇이 빠졌는지 알린다.
- **앱 크기:** 서명하지 않은 아이폰 빌드가 19.7MB에서 19.9MB로 늘었다. `bloc`을 뺀 뒤에도 19.9MB다.
- **빼는 방법:** 기능마다 `application/`의 notifier와 `return_parts.dart`, 맨 바깥 화면(`return_view.dart`, `fault_report_view.dart`), `lib/app/`과 진입점, `lib/core/`의 두 client에서 쓴다. 업무 규칙과 나머지 화면은 모른다.

## lottie 3.7.0 (2026-12-29)

- **목적:** 디자이너가 준 로티 파일을 그대로 재생한다. 스플래시에 쓴다.
- **비교한 대안**
  - 코드로 그리는 애니메이션: 라이브러리는 필요 없지만 움직임을 고칠 때마다 개발자가 코드로 옮겨야 한다.
  - `rive`: 조작에 반응하는 그림에 알맞지만 네이티브 코드가 함께 들어온다. 한 번 재생하는 데는 크다.
  - `flutter_native_splash`: 네이티브 첫 화면을 만들어 주는 도구다. 지금은 아이폰뿐이고 바꿀 파일이 적어 직접 고쳤다.
- **버전:** 3.8부터는 Dart 3.13이 필요하다. 지금 쓰는 Flutter 3.44.0에 맞는 가장 최근 것이 3.7.0이다.
- **라이선스와 보안:** 함께 들어온 것까지 모두 MIT다. 2026-12-29에 OSV에서 조회했고 설치된 버전에 알려진 취약점은 없었다.
- **함께 들어온 것:** `archive`, `posix`. 기존 패키지의 버전은 바뀌지 않았다.
- **실패할 때:** 파일을 읽지 못하면 스플래시 없이 앱을 연다.
- **앱 크기:** 서명하지 않은 아이폰 빌드가 18.8MB에서 19.6MB로 늘었다.
- **미확인:** 진짜 아이폰에서 장면이 끊기지 않는지.
- **빼는 방법:** `lib/app/splash.dart`에서만 쓴다.

## vector_graphics 1.3.2, vector_graphics_compiler 1.3.10 (2027-01-01)

- **목적:** SVG 그림을 그린다. Flutter는 SVG를 직접 읽지 못한다. `vector_graphics_compiler`가 빌드할 때 SVG를 미리 바꾸고, 앱에는 바뀐 파일을 그리는 `vector_graphics`만 들어간다.
- **비교한 대안**
  - `flutter_svg`: 2026-12-29부터 쓰다가 바꿨다. 앱이 SVG를 직접 해석해서 해석기가 앱에 들어간다.
  - 기본 아이콘이나 PNG: 디자이너가 주는 단색 아이콘이 늘면 배율마다 세 장씩 관리해야 한다.
  - 아이콘 글꼴 만들기: 아이콘을 바꿀 때마다 글꼴을 다시 만들어야 한다.
  - `CustomPainter`: 그림을 코드로 옮겨야 해서 디자이너가 준 파일을 그대로 쓸 수 없다.
- **라이선스와 보안:** 둘 다 BSD-3이고 Flutter 팀이 관리한다. 2027-01-01에 `vector_graphics_codec`까지 OSV에서 조회했고 알려진 취약점은 없었다.
- **함께 들어온 것:** 새로 들어온 것은 없다. `flutter_svg`가 데려온 것을 직접 쓴다.
- **지킬 것:** SVG는 `pubspec.yaml`에서 `transformers`가 붙은 폴더에만 둔다. 붙지 않으면 그림 자리가 빈다. 인터넷의 SVG는 부르지 않는다.
- **실패할 때:** 그림 자리만 비고 글과 버튼은 그대로다.
- **앱 크기:** `flutter_svg`를 쓸 때보다 0.43MB 작다.
- **빼는 방법:** `lib/design/components/warning_sign.dart`와 `lib/features/return/ui/parts/pictures.dart`에서만 쓴다. `WarningSign`을 기본 아이콘으로 바꾸면 된다.

## SUIT 2.0.5 글꼴 (2026-12-29)

- **목적:** 더스윙 앱에 들어가는 기능이라는 가정에 맞게 글자 모양을 맞춘다. 전에는 휴대폰의 기본 글꼴이었다.
- **고른 근거:** 더스윙 앱의 화면 녹화에서 글자 다섯 군데를 꺼내 글꼴 다섯 가지와 겹쳐 보았다. SUIT가 가장 비슷했다. 모양으로 판단한 것이고, 더스윙이 밝힌 것은 아니다.
- **비교한 대안**
  - `google_fonts`: 앱이 켜진 뒤 글꼴을 내려받아, 통신이 끊기면 다른 글꼴로 보인다.
  - 굵기가 이어지는 글꼴 파일 하나: 1.6MB로, 두 굵기만 넣는 것(0.7MB)보다 크다.
- **라이선스:** OFL-1.1. 앱에 넣어 나눠 줄 수 있고 라이선스 글을 함께 넣어야 한다. `assets/design/fonts/suit/LICENSE`도 앱에 들어간다.
- **받은 곳:** `github.com/sun-typeface/SUIT`의 `55118d9`. 파일은 고치지 않았다.
- **지킬 것:** 굵기는 400과 600만 있다. 다른 굵기를 쓰면 `test/architecture_test.dart`가 막는다.
- **빼는 방법:** `pubspec.yaml`의 `fonts`와 `lib/core/theme.dart`의 `_font`를 지운다.

## camera 0.12.2 (2026-12-27)

- **목적:** 반납 화면 안에서 카메라를 보여 주고 사진을 찍는다. 20초 제한과 안내를 카메라 위에 겹쳐야 한다.
- **비교한 대안**
  - `image_picker`: 시스템 카메라가 화면을 덮어 남은 시간을 보여 줄 수 없다.
  - 직접 구현: iOS와 안드로이드의 카메라 코드를 따로 만들고 유지해야 한다.
- **라이선스와 보안:** 함께 들어온 7개까지 모두 BSD-3이다. 2026-12-27에 OSV와 pub.dev 권고를 조회했고 알려진 취약점은 없었다.
- **함께 들어온 것:** `camera_android_camerax`, `camera_avfoundation`, `camera_platform_interface`, `camera_web`, `cross_file`, `flutter_plugin_android_lifecycle`, `stream_transform`. 기존 패키지의 버전은 바뀌지 않았다.
- **실패할 때:** 권한 거부나 고장이면 사진 없이 반납한다. 앱을 내리면 카메라를 놓고, 돌아오면 다시 켠다.
- **미확인:** 앱 크기와 빌드 시간이 얼마나 늘었는지, 안드로이드 동작.
- **빼는 방법:** `lib/core/camera/device_camera.dart`에서만 쓴다. 이 파일을 바꾸면 된다.

## httpx2 2.18.2의 http2, cryptography 51.0.1 (2026-12-29, 서버)

- **목적:** 애플 푸시는 HTTP/2와 ES256 서명만 받는다. 파이썬 표준 라이브러리에는 둘 다 없다.
- **비교한 대안**
  - Firebase Cloud Messaging: 계정과 SDK가 하나 더 필요하고 앱에도 라이브러리가 붙는다. 안드로이드를 만들 때 다시 본다.
  - APNs 전용 라이브러리: 요청 하나를 보내는 데 쓰기에는 크다.
  - `PyJWT`: 서명 한 번에 라이브러리를 하나 더 들인다. `cryptography`로 열 줄 남짓이면 된다.
- **라이선스와 보안:** `httpx2`는 BSD-3, `cryptography`는 Apache-2.0 또는 BSD-3, 함께 들어온 것은 MIT다. 2026-12-29에 다섯 개를 모두 OSV에서 조회했고 알려진 취약점은 없었다.
- **함께 들어온 것:** `h2`, `hpack`, `hyperframe`. `httpx2`와 `cryptography`는 다른 라이브러리가 이미 쓰던 것을 직접 적었고 버전은 바뀌지 않았다.
- **실패할 때:** 푸시만 가지 않는다. 판정과 반납은 그대로다.
- **빼는 방법:** `tool/judge/push.py`에서만 쓴다.

## vercel-blob 0.6.6 (2026-12-27, 서버)

- **목적:** 사진과 답을 비공개 저장소에 넣고, 세고, 지운다.
- **비교한 대안:** 저장소 주소를 직접 부르면 인증과 오류 처리를 새로 만들어야 한다. `vercel` 전체 묶음은 쓰지 않는 기능까지 16개를 끌고 온다.
- **라이선스와 보안:** MIT. 함께 들어온 것까지 2026-12-27에 OSV를 조회했고 알려진 취약점은 없었다.
- **함께 들어온 것:** `vercel-headers`, `vercel-internal-core`, `vercel-oidc`. 기존 패키지의 버전은 바뀌지 않았다.
- **실패할 때:** 답을 먼저 보내고 저장하므로 저장이 느리거나 실패해도 판정은 간다.
- **빼는 방법:** `tool/judge/shots.py`에서만 쓴다.

## flutter_localizations, intl 0.20.2 (2026-12-28)

- **목적:** 번역 문구를 고르고, 금액과 숫자를 언어에 맞게 적는다.
- **비교한 대안**
  - 직접 만든 번역 표: 복수형과 숫자 표기를 새로 만들어야 한다.
  - `easy_localization`: 매개변수가 빠져도 컴파일할 때 모른다.
- **라이선스와 보안:** 앞의 것은 Flutter SDK에 들어 있고 `intl`은 BSD-3이다. 2026-12-28에 OSV를 조회했고 `intl` 0.20.2의 알려진 취약점은 없었다.
- **함께 들어온 것:** 없음. 기존 패키지의 버전은 바뀌지 않았다. `intl` 버전은 Flutter SDK가 정하므로 Flutter와 함께 올린다.
- **실패할 때:** 문구가 빠지면 컴파일이 막힌다.
- **미확인:** 앱 크기가 얼마나 늘었는지.
- **빼는 방법:** `lib/l10n/`과 `tool/merge_l10n.dart`를 바꾸면 된다. 화면은 `AppLocalizations`만 부른다.

## go_router 17.5.0 (2026-12-29)

- **목적:** 기능이 늘 때 화면의 주소와 이동을 `lib/app/router.dart` 한곳에서 다룬다.
- **비교한 대안**
  - Flutter의 `Navigator`와 라우트 표: 알림이나 링크로 특정 화면을 열 때 주소를 읽는 코드를 직접 만들어야 한다.
  - `auto_route`: 코드 생성 단계가 하나 더 생긴다.
  - `go_router` 18: `material_ui`의 `MaterialApp`만 알아본다. 이 앱은 Flutter에 든 Material을 써서 화면 전환이 빠지고, 쓰지 않는 패키지 두 개가 붙는다.
- **라이선스와 보안:** 함께 들어온 것까지 BSD-3이다. 2026-12-29에 OSV를 조회했고 알려진 취약점은 없었다.
- **함께 들어온 것:** `logging`. 기존 패키지의 버전은 바뀌지 않았다.
- **실패할 때:** 모르는 주소로 들어오면 주행 화면으로 보낸다.
- **미확인:** 앱 크기가 얼마나 늘었는지, 알림을 눌러 특정 화면을 여는 것.
- **빼는 방법:** `lib/app/router.dart`와 `lib/main.dart`에서만 부른다.
- **올릴 때:** 앱을 `material_ui`로 옮기면 18로 올린다.

서버와의 통신은 `http` 패키지를 더하지 않고 표준 `dart:io`를 쓴다. 직접 쓴 네이티브 코드는 늦은 알림(`LateNotice`)과 통신 상태(`Connection`) 둘이고, 까닭은 [결정 기록](decisions.md)에 있다.
