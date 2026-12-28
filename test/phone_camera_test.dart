import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/domain/parking_judge.dart';
import 'package:return_assistant/ui/phone_camera.dart';

import 'korean_app.dart';

const _channel = MethodChannel('plugins.flutter.io/camera');

void main() {
  testWidgets('카메라를 켜지 못해도 사진 없이 반납할 수 있다', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    var asked = 0;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      asked++;
      throw PlatformException(code: 'CameraAccessDenied');
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));

    ParkingPhoto? sent;
    await tester.pumpWidget(
      koreanApp(
        Scaffold(
          body: PhoneCamera(secondsLeft: 20, onPhoto: (photo) => sent = photo),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(asked, 1);

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(asked, 2, reason: '설정에서 허용하고 돌아오면 다시 켜 본다');

    await tester.tap(find.text('사진 없이 반납하기'));
    expect(sent, isNotNull);
    expect(sent!.path, isNull);
  });
}
