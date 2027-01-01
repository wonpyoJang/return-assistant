@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/fault_report/ui/shooting/fault_camera.dart';
import 'package:return_assistant/features/return/domain/entity/parking_photo.dart';
import 'package:return_assistant/features/return/ui/camera/phone_camera.dart';

import 'korean_app.dart';
import 'mock_camera.dart';

const _name = 'return_assistant/shutter_keys';

/// 옆 버튼을 누르는 휴대폰. [heard]는 앱이 지금 듣고 있는지다.
class _Phone {
  _Phone(this.tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    const channel = MethodChannel(_name);
    messenger.setMockMethodCallHandler(channel, (call) async {
      heard = call.method == 'listen';
      return null;
    });
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      messenger.setMockMethodCallHandler(channel, null);
    });
  }

  final WidgetTester tester;
  bool heard = false;

  Future<void> press() async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      _name,
      const StandardMethodCodec().encodeSuccessEnvelope(null),
      (_) {},
    );
    await tester.pump();
  }
}

void main() {
  late List<ParkingPhoto> sent;
  setUp(() => sent = []);

  Widget camera({int? secondsLeft = 20, bool covered = false}) => koreanApp(
    Scaffold(
      body: PhoneCamera(
        log: (_) {},
        step: (
          secondsLeft: secondsLeft,
          covered: covered,
          onPhoto: sent.add,
          onCloseGuide: () {},
          onCancel: () {},
        ),
      ),
    ),
  );

  testWidgets('옆 버튼으로 반납 사진을 한 장만 찍는다', (tester) async {
    final phone = _Phone(tester);
    final file = Completer<String>();
    final calls = <String>[];
    mockCamera(tester, calls, () => file.future);
    await tester.pumpWidget(camera());
    await tester.pumpAndSettle();
    expect(phone.heard, isTrue);
    await phone.press();
    await phone.press();
    expect(phone.heard, isFalse, reason: '찍는 동안에는 버튼을 돌려준다');
    file.complete('photo.jpg');
    await tester.pumpAndSettle();
    expect(calls.where((call) => call == 'takePicture'), hasLength(1));
    expect(sent.single.path, 'photo.jpg');
  });

  testWidgets('안내를 읽거나 팝업이 떠 있으면 버튼을 가져가지 않는다', (tester) async {
    final phone = _Phone(tester);
    mockCamera(tester, [], () async => 'photo.jpg');
    await tester.pumpWidget(camera(secondsLeft: null));
    await tester.pumpAndSettle();
    expect(phone.heard, isFalse);

    await tester.pumpWidget(camera());
    await tester.pump();
    expect(phone.heard, isTrue);

    await tester.pumpWidget(camera(secondsLeft: null, covered: true));
    await tester.pump();
    expect(phone.heard, isFalse);
    expect(sent, isEmpty);
  });

  testWidgets('위에 다른 창이 뜬 동안에는 듣지 않는다', (tester) async {
    final phone = _Phone(tester);
    mockCamera(tester, [], () async => 'photo.jpg');
    await tester.pumpWidget(camera());
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(PhoneCamera));
    unawaited(
      showDialog<void>(context: context, builder: (_) => const Dialog()),
    );
    await tester.pumpAndSettle();
    expect(phone.heard, isFalse);
    Navigator.of(context, rootNavigator: true).pop();
    await tester.pumpAndSettle();
    expect(phone.heard, isTrue);
  });

  testWidgets('화면 읽기를 쓰면 볼륨 버튼을 그대로 둔다', (tester) async {
    final phone = _Phone(tester);
    mockCamera(tester, [], () async => 'photo.jpg');
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(camera());
    await tester.pumpAndSettle();
    expect(phone.heard, isFalse);
  });

  testWidgets('고장 난 곳도 옆 버튼으로 찍는다', (tester) async {
    final phone = _Phone(tester);
    mockCamera(tester, [], () async => 'broken.jpg');
    final photos = <String>[];
    await tester.pumpWidget(
      koreanApp(
        Scaffold(
          body: FaultCamera(step: (onPhoto: photos.add, onClose: () {})),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await phone.press();
    await tester.pumpAndSettle();
    expect(photos, ['broken.jpg']);
  });

  testWidgets('버튼을 듣지 못하는 휴대폰에서도 화면의 셔터로 찍는다', (tester) async {
    mockCamera(tester, [], () async => 'photo.jpg');
    await tester.pumpWidget(camera());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('사진 찍기'));
    await tester.pumpAndSettle();
    expect(sent.single.path, 'photo.jpg');
    expect(tester.takeException(), isNull);
  });

  test('두 휴대폰의 코드가 같은 통로로 설정을 연다', () {
    for (final path in [
      'ios/Runner/AppDelegate.swift',
      'android/app/src/main/kotlin/dev/sample/return_assistant/MainActivity.kt',
    ]) {
      expect(
        File(path).readAsStringSync(),
        contains('"return_assistant/settings"'),
      );
    }
  });

  test('두 휴대폰의 코드가 같은 통로로 알린다', () {
    for (final path in [
      'ios/Runner/ShutterKeys.swift',
      'android/app/src/main/kotlin/dev/sample/return_assistant/ShutterKeys.kt',
    ]) {
      expect(File(path).readAsStringSync(), contains('"$_name"'));
    }
  });
}
