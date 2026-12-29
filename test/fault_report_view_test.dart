import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/fault_report/application/state/fault_report_notifier.dart';
import 'package:return_assistant/features/fault_report/application/state/fault_report_state.dart';
import 'package:return_assistant/features/fault_report/domain/entity/fault_report.dart';
import 'package:return_assistant/features/fault_report/domain/value_object/fault_part.dart';
import 'package:return_assistant/features/fault_report/ui/fault_report_view.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

import 'screens.dart';

class _StillNotifier extends FaultReportNotifier {
  _StillNotifier(this._state);
  final FaultReportState _state;

  @override
  FaultReportState build() => _state;
}

Widget _view(FaultReportState state) => ProviderScope(
  key: ValueKey(state),
  overrides: [faultReportProvider.overrideWith(() => _StillNotifier(state))],
  child: FaultReportView(
    camera: (_) => const SizedBox(),
    onClose: () {},
    onStopRiding: () {},
  ),
);

const _chain = FaultReport('f', parts: {FaultPart.pedalOrChain});
final _all = FaultReport('f', parts: FaultPart.values.toSet(), photo: 'a.jpg');
final _states = <FaultReportState>[
  const WritingReport(FaultReport('f')),
  WritingReport(_all),
  SendingReport(_all),
  ReportNotSent(_all),
  const ReportSent(_chain),
  ReportSent(_all),
];

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    for (final scale in [1.3, 1.6, 3.1]) {
      testWidgets('$locale: 좁은 화면에서 글자가 $scale배여도 넘치지 않는다', (tester) async {
        tester.view
          ..physicalSize = const Size(320, 568)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        for (final state in _states) {
          await tester.pumpWidget(
            app(_view(state), locale: locale, textScale: scale),
          );
          await tester.pump();
          expect(tester.takeException(), isNull, reason: '$state');
        }
      });
    }
  }

  testWidgets('누를 곳이 충분히 크고 이름이 있다', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final state in _states) {
      await tester.pumpWidget(app(_view(state)));
      await tester.pump();
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }
    semantics.dispose();
  });

  for (final brightness in Brightness.values) {
    testWidgets('${brightness.name}: 글자와 배경의 대비가 충분하다', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final state in _states) {
        await tester.pumpWidget(app(_view(state), brightness: brightness));
        await tester.pump(const Duration(seconds: 1));
        await expectLater(
          tester,
          meetsGuideline(textContrastGuideline),
          reason: '$state',
        );
      }
      semantics.dispose();
      // Flutter 3.44의 대비 검사는 웹에서 이미 버린 그림을 읽어 실패한다.
    }, skip: kIsWeb);
  }

  testWidgets('고른 곳과 바뀐 화면을 스크린 리더가 읽는다', (tester) async {
    final semantics = tester.ensureSemantics();
    const korean = Locale('ko');
    await tester.pumpWidget(
      app(_view(const WritingReport(_chain)), locale: korean),
    );
    await tester.pump();
    expect(
      tester.getSemantics(find.text('페달·체인')),
      isSemantics(isButton: true, isSelected: true, label: '페달·체인'),
    );
    expect(
      tester.getSemantics(find.text('바퀴')),
      isSemantics(isButton: true, isSelected: false, label: '바퀴'),
    );
    for (final (state, text) in [
      (WritingReport(_all), '위험할 수'),
      (const SendingReport(_chain), '보내는 중'),
      (ReportSent(_all), '그만 타'),
      (const ReportSent(_chain), '신고했어요'),
      (const ReportNotSent(_chain), '보내지 못했어요'),
    ]) {
      await tester.pumpWidget(app(_view(state), locale: korean));
      await tester.pump();
      final live = find.semantics.byPredicate(
        (node) => node.flagsCollection.isLiveRegion,
      );
      expect(live, findsOne, reason: '$state');
      expect(live.evaluate().single.label, contains(text), reason: '$state');
    }
    semantics.dispose();
  });
}
