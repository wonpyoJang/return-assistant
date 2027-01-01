import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/camera/device_camera.dart';
import 'package:return_assistant/core/camera/viewfinder.dart';

import 'mock_camera.dart';

/// 가짜 카메라는 1920×1080을 준다.
const _wide = 1920 / 1080;

void main() {
  Future<void> open(WidgetTester tester, Size frame) async {
    tester.view
      ..physicalSize = frame
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    mockCamera(tester, [], () async => null);
    await tester.pumpWidget(
      MaterialApp(
        home: DeviceCamera(builder: (_, camera) => Viewfinder(camera)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> turn(WidgetTester tester, DeviceOrientation way) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter.io/cameraPlugin/device',
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('orientation_changed', {'orientation': way.name}),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  Rect picture(WidgetTester tester) => tester.getRect(find.byType(AspectRatio));

  testWidgets('세로로 든 휴대폰에서는 틀을 빈틈없이 채운다', (tester) async {
    await open(tester, const Size(393, 543));
    final shown = picture(tester);
    expect(shown.width / shown.height, closeTo(1 / _wide, 0.01));
    expect(shown.width, greaterThanOrEqualTo(392.9));
    expect(shown.height, greaterThanOrEqualTo(542.9));
  });

  testWidgets('가로로 들면 눌리지 않고, 다시 세우면 돌아온다', (tester) async {
    await open(tester, const Size(1000, 600));
    await turn(tester, DeviceOrientation.landscapeLeft);
    var shown = picture(tester);
    expect(shown.width / shown.height, closeTo(_wide, 0.01));

    await turn(tester, DeviceOrientation.portraitUp);
    shown = picture(tester);
    expect(shown.width / shown.height, closeTo(1 / _wide, 0.01));
  });

  testWidgets('세로로 고정된 아이폰은 옆으로 기울여도 그림이 그대로 찬다', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view.display
      ..size = const Size(393, 852)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.display.reset);
    await open(tester, const Size(393, 543));
    final upright = picture(tester);
    for (final (way, turns) in [
      (DeviceOrientation.landscapeLeft, 1),
      (DeviceOrientation.landscapeRight, 3),
      (DeviceOrientation.portraitDown, 2),
      (DeviceOrientation.portraitUp, 0),
    ]) {
      await turn(tester, way);
      expect(
        picture(tester),
        rectMoreOrLessEquals(upright, epsilon: 0.1),
        reason: '$way',
      );
      final box = tester.widget<RotatedBox>(find.byType(RotatedBox));
      expect(box.quarterTurns, turns, reason: '$way');
    }
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('화면이 함께 도는 아이패드에서는 그림을 돌리지 않는다', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view.display
      ..size = const Size(1194, 834)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.display.reset);
    // 분할 화면이라 가로로 들어도 창은 세로로 길다.
    await open(tester, const Size(500, 700));
    await turn(tester, DeviceOrientation.landscapeLeft);
    final shown = picture(tester);
    expect(shown.width / shown.height, closeTo(_wide, 0.01));
    debugDefaultTargetPlatformOverride = null;
  });

  for (final (name, frame) in [
    ('짧은 휴대폰', const Size(375, 431)),
    ('편 폴드', const Size(750, 562)),
    ('플립 바깥', const Size(360, 300)),
    ('세로로 든 채 넓은 창', const Size(1000, 600)),
  ]) {
    testWidgets('$name: 많이 잘릴 틀에서는 찍힐 모습을 다 보인다', (tester) async {
      await open(tester, frame);
      final shown = picture(tester);
      expect((Offset.zero & frame).inflate(0.1).contains(shown.topLeft), true);
      expect(shown.width, lessThanOrEqualTo(frame.width + 0.1));
      expect(shown.height, closeTo(frame.height, 0.1));
    });
  }
}
