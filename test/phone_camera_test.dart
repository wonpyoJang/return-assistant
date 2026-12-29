import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/domain/parking_judge.dart';
import 'package:return_assistant/features/return/ui/camera/phone_camera.dart';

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
    var cancelled = false;
    var guideClosed = false;
    await tester.pumpWidget(
      koreanApp(
        Scaffold(
          body: PhoneCamera(
            step: (
              secondsLeft: null,
              covered: false,
              onPhoto: (photo) => sent = photo,
              onCloseGuide: () => guideClosed = sent == null,
              onCancel: () => cancelled = true,
            ),
          ),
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

    await tester.tap(find.text('계속 타기'));
    expect(cancelled, isTrue);
    expect(sent, isNull);

    await tester.tap(find.text('사진 없이 반납하기'));
    expect(sent, isNotNull);
    expect(sent!.path, isNull);
    expect(guideClosed, isTrue, reason: '안내를 닫아야 사진을 받는다');
  });
}
