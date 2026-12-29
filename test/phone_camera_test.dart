import 'dart:async';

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

    final lines = <String>[];
    ParkingPhoto? sent;
    var cancelled = false;
    var guideClosed = false;
    await tester.pumpWidget(
      koreanApp(
        Scaffold(
          body: PhoneCamera(
            log: lines.add,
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
    expect(
      lines.single,
      allOf(startsWith('켜지 못함'), contains('CameraAccessDenied')),
    );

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

  testWidgets('찍지 못하면 까닭을 남기고 사진 없이 넘어간다', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    const codec = StandardMethodCodec();
    messenger.setMockMethodCallHandler(_channel, (call) async {
      switch (call.method) {
        case 'availableCameras':
          return [
            {'name': 'back', 'lensFacing': 'back', 'sensorOrientation': 90},
          ];
        case 'create':
          return {'cameraId': 1};
        case 'initialize':
          unawaited(
            messenger.handlePlatformMessage(
              'flutter.io/cameraPlugin/camera1',
              codec.encodeMethodCall(
                const MethodCall('initialized', {
                  'previewWidth': 1920.0,
                  'previewHeight': 1080.0,
                  'exposureMode': 'auto',
                  'exposurePointSupported': false,
                  'focusMode': 'auto',
                  'focusPointSupported': false,
                }),
              ),
              (_) {},
            ),
          );
        case 'takePicture':
          throw PlatformException(code: 'captureFailure');
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));

    final lines = <String>[];
    final sent = <ParkingPhoto>[];
    await tester.pumpWidget(
      koreanApp(
        Scaffold(
          body: PhoneCamera(
            log: lines.add,
            step: (
              secondsLeft: 30,
              covered: false,
              onPhoto: sent.add,
              onCloseGuide: () {},
              onCancel: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(lines, isEmpty);

    await tester.tap(find.byTooltip('사진 찍기'));
    await tester.pumpAndSettle();
    expect(sent.single.path, isNull);
    expect(
      lines.single,
      allOf(startsWith('찍지 못함'), contains('captureFailure')),
    );
  });
}
