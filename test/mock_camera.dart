import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const cameraChannel = MethodChannel('plugins.flutter.io/camera');

/// 켜지고 찍히는 카메라. [shoot]이 사진의 경로를 준다.
void mockCamera(
  WidgetTester tester,
  List<String> calls,
  Future<Object?> Function() shoot,
) {
  final messenger = tester.binding.defaultBinaryMessenger;
  const codec = StandardMethodCodec();
  messenger.setMockMethodCallHandler(cameraChannel, (call) async {
    calls.add(call.method);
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
        return shoot();
    }
    return null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(cameraChannel, null));
}
