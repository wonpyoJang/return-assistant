import 'dart:ui' show DisplayFeatureState;

import 'package:flutter/widgets.dart';

/// 펼친 휴대폰이나 태블릿처럼 넓은 창. 기기 이름이나 방향으로 나누지 않는다.
bool isWideWindow(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 600;

/// 접은 휴대폰의 바깥 화면처럼 낮은 창. 그림을 빼고 글과 버튼을 먼저 보인다.
bool isShortWindow(BuildContext context) =>
    MediaQuery.sizeOf(context).height < 480;

<<<<<<< HEAD
/// 반쯤 접어 세운 휴대폰의 접힌 선. 위치는 창의 왼쪽 위에서 잰다.
/// 안드로이드만 알려 준다.
Rect? halfFoldOf(BuildContext context) {
  for (final feature in MediaQuery.displayFeaturesOf(context)) {
    if (feature.state == DisplayFeatureState.postureHalfOpened) {
      return feature.bounds;
    }
  }
  return null;
}

/// 접힌 선이 화면을 위아래로 나눈다. 플립을 책상에 세운 모습이다.
bool isHalfFoldedFlat(BuildContext context) => switch (halfFoldOf(context)) {
  final fold? => fold.width > fold.height,
  null => false,
};
=======
/// 지도와 정보를 나란히 둘 만큼 넓거나, 위아래로 쌓기에는 낮은 창.
bool isSideBySideWindow(BuildContext context) {
  final Size(:width, :height) = MediaQuery.sizeOf(context);
  return width >= 840 || (width >= 600 && height < 700);
}
>>>>>>> feature/side-riding
