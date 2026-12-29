# 외부 라이브러리 기록

## flutter_svg 2.6.0 (2026-12-29)

- **목적:** SVG 그림을 그린다. Flutter는 SVG를 직접 읽지 못한다.
- **비교한 대안**
  - 기본 아이콘이나 PNG: 지금 한 장이면 충분하다. 다만 디자이너가 주는 단색 아이콘이 늘면 배율마다 세 장씩 관리해야 한다. 큰 앱을 가정해 넣었다.
  - 아이콘 글꼴 만들기: 라이브러리는 필요 없지만, 아이콘을 바꿀 때마다 글꼴을 다시 만들어야 한다.
  - `CustomPainter`: 그림을 코드로 옮겨야 해서 디자이너가 준 파일을 그대로 쓸 수 없다.
- **라이선스와 보안:** `flutter_svg`, `path_parsing`, `petitparser`, `xml`은 MIT, 나머지는 BSD-3이다. 2026-12-29에 열 개를 모두 OSV에서 조회했고 설치된 버전에 알려진 취약점은 없었다.
- **함께 들어온 것:** `http`, `http_parser`, `path_parsing`, `petitparser`, `typed_data`, `vector_graphics`, `vector_graphics_codec`, `vector_graphics_compiler`, `xml`. 기존 패키지의 버전은 바뀌지 않았다.
- **지킬 것:** `http`가 함께 들어왔지만 앱의 통신은 계속 `api_client.dart`만 쓴다. 인터넷의 SVG는 부르지 않는다.
- **실패할 때:** 그림 자리만 비고 글과 버튼은 그대로다.
- **미확인:** 앱 크기가 얼마나 늘었는지.
- **빼는 방법:** `lib/core/pictures.dart`에서만 쓴다. `WarningSign`을 기본 아이콘으로 바꾸면 된다.

## SUIT 2.0.5 글꼴 (2026-12-29)

- **목적:** 더스윙 앱에 들어가는 기능이라는 가정에 맞게 글자 모양을 맞춘다. 전에는 기기의 기본 글꼴이었다.
- **고른 근거:** 더스윙 앱의 화면 녹화에서 글자 다섯 군데를 꺼내 글꼴 다섯 가지와 겹쳐 보았다. SUIT가 가장 비슷했다. 모양으로 판단한 것이고, 더스윙이 밝힌 것은 아니다.
- **비교한 대안**
  - `google_fonts`: 앱이 켜진 뒤 글꼴을 내려받아, 통신이 끊기면 다른 글꼴로 보인다.
  - 굵기가 이어지는 글꼴 파일 하나: 1.6MB로, 두 굵기만 넣는 것(0.7MB)보다 크다.
- **라이선스:** OFL-1.1. 앱에 넣어 나눠 줄 수 있고 라이선스 글을 함께 넣어야 한다. `assets/fonts/suit/LICENSE`도 앱에 들어간다.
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
- **실패할 때:** 1초 넘게 걸리거나 오류가 나면 저장을 포기하고 답부터 보낸다.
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
- **빼는 방법:** `lib/l10n/`을 바꾸면 된다. 화면은 `AppLocalizations`만 부른다.

## bloc 9.2.2 (2026-12-29)

- **목적:** `application` 층의 `ReturnCubit`이 Flutter 없이 상태를 알린다.
- **비교한 대안**
  - `flutter_bloc`을 그대로 부르기: Flutter가 딸려 와 `application`의 층 규칙을 깬다.
  - `Stream`으로 직접 만들기: 화면이 쓰는 `BlocConsumer`에 맞추는 코드가 따로 든다.
- **라이선스와 보안:** MIT. 2026-12-29에 OSV를 조회했고 알려진 취약점은 없었다.
- **함께 들어온 것:** 없음. `flutter_bloc`이 이미 쓰던 것을 직접 적었고 버전은 바뀌지 않았다.
- **빼는 방법:** `lib/features/return/application/return_cubit.dart`에서만 부른다. 화면은 `flutter_bloc`을 쓴다.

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

서버와의 통신은 `http` 패키지를 더하지 않고 표준 `dart:io`를 쓴다. 직접 쓴 네이티브 코드는 아이폰 알림(`ios/Runner/LateNotice.swift`) 하나이고, 까닭은 [결정 기록](decisions.md)에 있다.
