import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/design_samples.dart';
import 'package:return_assistant/core/theme.dart';
import 'package:return_assistant/design/components/buttons.dart';
import 'package:return_assistant/design/components/map_pill.dart';
import 'package:return_assistant/design/layouts/actions_layout.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

Widget _alone(Widget part, Brightness brightness, {Color? ground}) =>
    MaterialApp(
      theme: appTheme(brightness),
      home: Scaffold(
        backgroundColor: ground,
        body: Center(child: part),
      ),
    );

void main() {
  void nothing() {}
  final samples = [
    for (final group in designGroups(
      lookupAppLocalizations(const Locale('en')),
    ))
      ...group.samples,
  ];

  for (final brightness in Brightness.values) {
    for (final sample in samples) {
      testWidgets('${brightness.name} ${sample.name}: 글자가 바탕에서 잘 보인다', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          _alone(sample.part, brightness, ground: sample.ground),
        );
        await tester.pump(const Duration(seconds: 1));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tester.pumpWidget(const SizedBox());
        semantics.dispose();
        // Flutter 3.44의 대비 검사는 웹에서 이미 버린 그림을 읽어 실패한다.
      }, skip: kIsWeb);
    }
  }

  testWidgets('누를 수 없는 지도 버튼은 화면 읽기가 읽지 않는다', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final onTap in [null, nothing]) {
      final pill = MapPill(icon: Icons.build, label: 'Report', onTap: onTap);
      await tester.pumpWidget(_alone(pill, Brightness.light));
      expect(
        find.bySemanticsLabel('Report'),
        onTap == null ? findsNothing : findsOneWidget,
      );
    }
    semantics.dispose();
  });

  for (final (scale, stays) in [(1.0, true), (1.5, true), (1.6, false)]) {
    testWidgets('글자가 $scale배면 버튼이 ${stays ? '아래에 남는다' : '글과 함께 스크롤한다'}', (
      tester,
    ) async {
      await tester.pumpWidget(
        _alone(
          MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: ActionsLayout(
              actions: [MainButton('Go', onPressed: nothing)],
              child: const SizedBox(height: 2000),
            ),
          ),
          Brightness.light,
        ),
      );
      expect(
        find.byType(MainButton).hitTestable(),
        stays ? findsOneWidget : findsNothing,
      );
      await tester.ensureVisible(find.byType(MainButton));
      await tester.pump();
      expect(find.byType(MainButton).hitTestable(), findsOneWidget);
    });
  }
}
