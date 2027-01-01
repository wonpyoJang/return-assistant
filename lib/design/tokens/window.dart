import 'dart:ui' show DisplayFeature, DisplayFeatureState;

import 'package:flutter/widgets.dart';

/// 펼친 휴대폰이나 태블릿처럼 넓은 창. 기기 이름이나 방향으로 나누지 않는다.
bool isWideWindow(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 600;

/// 접은 휴대폰의 바깥 화면처럼 낮은 창. 그림을 빼고 글과 버튼을 먼저 보인다.
bool isShortWindow(BuildContext context) =>
    MediaQuery.sizeOf(context).height < 480;

/// 반쯤 접어 세운 휴대폰의 접힌 선. 위치는 창의 왼쪽 위에서 잰다.
/// 안드로이드만 알려 준다. 창을 나눠 써서 선의 한쪽이 너무 좁으면 없는 것으로
/// 본다. 좁은 칸에는 셔터와 버튼이 들어가지 않는다.
Rect? halfFoldOf(BuildContext context) {
  final Size(:width, :height) = MediaQuery.sizeOf(context);
  for (final DisplayFeature(:state, :bounds) in MediaQuery.displayFeaturesOf(
    context,
  )) {
    if (state != DisplayFeatureState.postureHalfOpened) continue;
    final (before, after) = bounds.width > bounds.height
        ? (bounds.top, height - bounds.bottom)
        : (bounds.left, width - bounds.right);
    if (before >= 200 && after >= 200) return bounds;
  }
  return null;
}

/// 접힌 선이 화면을 위아래로 나눈다. 플립을 책상에 세운 모습이다.
bool isHalfFoldedFlat(BuildContext context) => switch (halfFoldOf(context)) {
  final fold? => fold.width > fold.height,
  null => false,
};

/// 지도와 정보를 나란히 둘 만큼 넓거나, 위아래로 쌓기에는 낮은 창.
bool isSideBySideWindow(BuildContext context) {
  final Size(:width, :height) = MediaQuery.sizeOf(context);
  return width >= 840 || (width >= 600 && height < 700);
}
