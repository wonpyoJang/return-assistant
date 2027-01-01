import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/design/design.dart';
import 'package:return_assistant/features/fault_report/ui/shooting/fault_camera.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

import 'mock_camera.dart';
import 'screens.dart';

void main() {
  late List<String> photos;
  late int closed;

  Future<void> open(
    WidgetTester tester, {
    Locale locale = const Locale('ko'),
    double textScale = 1,
  }) async {
    photos = [];
    closed = 0;
    await tester.pumpWidget(
      app(
        ColoredBox(
          color: DesignColors.camera,
          child: FaultCamera(
            step: (onPhoto: photos.add, onClose: () => closed++),
          ),
        ),
        locale: locale,
        textScale: textScale,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('찍은 사진의 경로를 넘긴다', (tester) async {
    mockCamera(tester, [], () async => 'photo.jpg');
    await open(tester);
    await tester.tap(find.byTooltip('사진 찍기'));
    await tester.pumpAndSettle();
    expect(photos, ['photo.jpg']);
  });

  testWidgets('찍지 못하면 까닭을 알리고 신고로 돌아가게 한다', (tester) async {
    mockCamera(tester, [], () => throw PlatformException(code: 'failure'));
    await open(tester);
    await tester.tap(find.byTooltip('사진 찍기'));
    await tester.pumpAndSettle();
    expect(photos, isEmpty);
    expect(findWords('사진을 찍지 못했어요'), findsOneWidget);
    expect(find.text('설정 열기'), findsNothing, reason: '고장이다');
    await tester.tap(find.text('신고로 돌아가기'));
    expect(closed, 1);
  });

  testWidgets('카메라를 켜지 못해도 신고로 돌아갈 수 있다', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      cameraChannel,
      (_) async => throw PlatformException(code: 'CameraAccessDenied'),
    );
    addTearDown(() => messenger.setMockMethodCallHandler(cameraChannel, null));
    await open(tester);
    expect(find.text('설정 열기'), findsOneWidget);
    await tester.tap(find.text('신고로 돌아가기'));
    expect(closed, 1);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: 글자가 가장 커도 넘치지 않고 셔터를 누를 수 있다', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      mockCamera(tester, [], () => throw PlatformException(code: 'failure'));
      await open(tester, locale: locale, textScale: 3.1);
      expect(tester.takeException(), isNull);
      final semantics = tester.ensureSemantics();
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
      final l10n = lookupAppLocalizations(locale);
      await tester.tap(find.byTooltip(l10n.cameraShoot));
      await tester.pumpAndSettle();
      expect(findWords(l10n.faultNoCameraTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
