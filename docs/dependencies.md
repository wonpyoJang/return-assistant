# 외부 라이브러리 기록

## camera 0.12.2 (2026-12-27)

- **목적:** 반납 화면 안에서 카메라를 보여 주고 사진을 찍는다. 20초 제한과 안내를 카메라 위에 겹쳐야 한다.
- **비교한 대안**
  - `image_picker`: 시스템 카메라가 화면을 덮어 남은 시간을 보여 줄 수 없다.
  - 직접 구현: iOS와 안드로이드의 카메라 코드를 따로 만들고 유지해야 한다.
- **라이선스와 보안:** 함께 들어온 7개까지 모두 BSD-3이다. 2026-12-27에 OSV와 pub.dev 권고를 조회했고 알려진 취약점은 없었다.
- **함께 들어온 것:** `camera_android_camerax`, `camera_avfoundation`, `camera_platform_interface`, `camera_web`, `cross_file`, `flutter_plugin_android_lifecycle`, `stream_transform`. 기존 패키지의 버전은 바뀌지 않았다.
- **실패할 때:** 권한 거부나 고장이면 사진 없이 반납한다. 앱을 내리면 카메라를 놓고, 돌아오면 다시 켠다.
- **미확인:** 앱 크기와 빌드 시간이 얼마나 늘었는지, 안드로이드 동작.
- **빼는 방법:** `lib/ui/phone_camera.dart`에서만 쓴다. 이 파일을 바꾸면 된다.

맥과의 통신은 `http` 패키지를 더하지 않고 표준 `dart:io`를 쓴다. 직접 쓴 네이티브 코드는 없다.
