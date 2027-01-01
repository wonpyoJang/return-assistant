import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:return_assistant/app/router.dart';
import 'package:return_assistant/design/design.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/ui/answer/notice_banner.dart';
import 'package:return_assistant/main.dart';

import 'screens.dart';

GoRouter _emptyRouter() => appRouter(
  ride: (_) => const Scaffold(),
  faultReport: (_) => const SizedBox(),
  places: (_) => const SizedBox(),
  parkings: (_) => const SizedBox(),
  parking: (_) => const SizedBox(),
  scan: (_) => const SizedBox(),
  bike: (_) => const SizedBox(),
);

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('${brightness.name}: 글자와 배경의 대비가 충분하다', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final state in states) {
        await tester.pumpWidget(app(view(state), brightness: brightness));
        await tester.pump(const Duration(seconds: 1));
        await expectLater(
          tester,
          meetsGuideline(textContrastGuideline),
          reason: '$state',
        );
      }
      for (final late in [
        NoticeBanner(ParkingIssue.tactilePaving, onClose: () {}),
        view(waiting, lateIssue: ParkingIssue.tactilePaving),
        view(waiting, lateIssue: ParkingIssue.noVehicle),
      ]) {
        await tester.pumpWidget(app(late, brightness: brightness));
        await tester.pump(const Duration(seconds: 1));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
      await tester.pumpWidget(const SizedBox());
      semantics.dispose();
      // Flutter 3.44의 대비 검사는 웹에서 이미 버린 그림을 읽어 실패한다.
    }, skip: kIsWeb);

    testWidgets('${brightness.name}: 휴대폰의 대비 증가를 따른다', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(highContrast: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final router = _emptyRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(ReturnAssistantApp(router: router));
      await tester.pump();
      final context = tester.element(find.byType(Scaffold));
      final colors = Theme.of(context).colorScheme;
      expect(colors.brightness, brightness);
      expect(
        colors.onSurfaceVariant,
        DesignColors.onSurfaceQuietStrong.on(brightness),
      );
      expect(
        DesignColors.discount.of(context),
        DesignColors.discountStrong.on(brightness),
      );
    });

    testWidgets('휴대폰이 ${brightness.name}이면 앱도 따른다', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final router = _emptyRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(ReturnAssistantApp(router: router));
      await tester.pump();
      final context = tester.element(find.byType(Scaffold));
      expect(Theme.of(context).brightness, brightness);
    });
  }
}
