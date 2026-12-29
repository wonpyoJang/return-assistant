import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/design_samples.dart';
import 'package:return_assistant/design/components/buttons.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';
import 'package:return_assistant/main_design.dart';

void main() {
  for (final width in [360.0, 1200.0]) {
    testWidgets('너비 $width: 언어와 글자 크기를 바꿔도 넘치지 않는다', (tester) async {
      tester.view
        ..physicalSize = Size(width, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const DesignApp());
      for (final choice in ['한국어', '200%', 'English', '150%']) {
        await tester.tap(find.text(choice));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull, reason: choice);
        final language = switch (choice) {
          '한국어' || '200%' => 'ko',
          _ => 'en',
        };
        final l10n = lookupAppLocalizations(Locale(language));
        expect(find.text(l10n.designLayouts), findsOneWidget, reason: choice);
      }
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('부품마다 밝은 화면과 어두운 화면이 하나씩 있다', (tester) async {
    tester.platformDispatcher.localesTestValue = [const Locale('en')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(const DesignApp());
    final l10n = lookupAppLocalizations(const Locale('en'));
    final names = [
      for (final group in designGroups(l10n))
        for (final sample in group.samples) sample.name,
    ];
    for (final name in names) {
      expect(find.text(name), findsOneWidget);
    }
    final button = find.widgetWithText(MainButton, l10n.faultSend);
    expect(
      {for (final at in button.evaluate()) Theme.of(at).brightness},
      {...Brightness.values},
    );
    await tester.pumpWidget(const SizedBox());
  });
}
