import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/domain/entity/parking_photo.dart';
import 'package:return_assistant/features/return/ui/camera/phone_camera.dart';

import 'korean_app.dart';
import 'mock_camera.dart';

void main() {
  testWidgets('카메라를 켜지 못해도 사진 없이 반납할 수 있다', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    var asked = 0;
    final again = Completer<void>();
    messenger.setMockMethodCallHandler(cameraChannel, (call) async {
      asked++;
      if (asked == 2) await again.future;
      throw PlatformException(code: 'CameraAccessDenied');
    });
    addTearDown(() => messenger.setMockMethodCallHandler(cameraChannel, null));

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
    await tester.pump();
    expect(find.text('사진 없이 반납하기'), findsOneWidget, reason: '다시 켜는 동안에도');
    again.complete();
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

  group('카메라를 켜지 못하면', () {
    const settings = MethodChannel('return_assistant/settings');

    Future<void> fail(WidgetTester tester, String code) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        cameraChannel,
        (_) async => throw PlatformException(code: code),
      );
      addTearDown(
        () => messenger.setMockMethodCallHandler(cameraChannel, null),
      );
      await tester.pumpWidget(
        koreanApp(
          Scaffold(
            body: PhoneCamera(
              log: (_) {},
              step: (
                secondsLeft: null,
                covered: false,
                onPhoto: (_) {},
                onCloseGuide: () {},
                onCancel: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('사진 없이 반납하기'), findsOneWidget);
    }

    for (final code in [
      'CameraAccessDenied',
      'CameraAccessDeniedWithoutPrompt',
    ]) {
      testWidgets('$code: 설정을 바로 열 수 있다', (tester) async {
        final calls = <String>[];
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(settings, (call) async {
          calls.add(call.method);
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(settings, null));
        await fail(tester, code);
        expect(find.textContaining('설정에서 카메라를'), findsOneWidget);
        await tester.tap(find.text('설정 열기'));
        await tester.pump();
        expect(calls, ['open']);
      });
    }

    for (final code in ['CameraAccessRestricted', 'cameraNotFound']) {
      testWidgets('$code: 할 일이 없는 설정을 말하지 않는다', (tester) async {
        await fail(tester, code);
        expect(find.textContaining('설정'), findsNothing);
      });
    }

    testWidgets('설정이 열리지 않아도 오류를 내지 않는다', (tester) async {
      await fail(tester, 'CameraAccessDenied');
      await tester.tap(find.text('설정 열기'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  group('카메라가 켜지면', () {
    late List<String> calls;
    late Future<Object?> Function() shoot;
    late List<String> lines;
    late List<ParkingPhoto> sent;

    Future<void> open(WidgetTester tester) async {
      calls = [];
      lines = [];
      sent = [];
      mockCamera(tester, calls, () => shoot());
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
    }

    testWidgets('찍지 못하면 까닭을 남기고 사진 없이 넘어간다', (tester) async {
      shoot = () => throw PlatformException(code: 'captureFailure');
      await open(tester);
      await tester.tap(find.byTooltip('사진 찍기'));
      await tester.pumpAndSettle();
      expect(sent.single.path, isNull);
      expect(
        lines.single,
        allOf(startsWith('찍지 못함'), contains('captureFailure')),
      );
    });

    testWidgets('찍는 동안에는 다시 누를 수 없고 카메라를 놓지 않는다', (tester) async {
      final file = Completer<String>();
      shoot = () => file.future;
      await open(tester);
      await tester.tap(find.byTooltip('사진 찍기'));
      await tester.pump();
      await tester.tap(find.byTooltip('사진 찍기'));
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(calls.where((call) => call == 'takePicture'), hasLength(1));
      expect(calls, isNot(contains('dispose')));

      file.complete('photo.jpg');
      await tester.pumpAndSettle();
      expect(sent.single.path, 'photo.jpg');
    });

    testWidgets('앱을 내리면 카메라를 놓고 돌아오면 다시 켠다', (tester) async {
      shoot = () async => 'photo.jpg';
      await open(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(calls, contains('dispose'));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(calls.where((call) => call == 'create'), hasLength(2));
      await tester.tap(find.byTooltip('사진 찍기'));
      await tester.pumpAndSettle();
      expect(sent.single.path, 'photo.jpg');
    });
  });
}
