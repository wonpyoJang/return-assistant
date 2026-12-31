import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/ui/answer/notice_banner.dart';
import 'package:return_assistant/features/return/ui/labels.dart';

import 'screens.dart';

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: 좁은 화면과 큰 글자에서도 넘치지 않는다', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final state in states) {
        await tester.pumpWidget(
          app(view(state), locale: locale, textScale: 1.3),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$state');
      }
      for (final issue in ParkingIssue.values) {
        await tester.pumpWidget(
          app(NoticeBanner(issue, onClose: () {}), locale: locale),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: issue.name);
      }
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final (device, title, fare) in [
    (const Locale('ko', 'KR'), '반납 완료 · 1234분 이용', '1,234,500원'),
    (const Locale('en', 'GB'), 'Ride ended · 1234 min', '₩1,234,500'),
    (const Locale('ja', 'JP'), 'Ride ended · 1234 min', '₩1,234,500'),
  ]) {
    testWidgets('휴대폰 언어가 $device이면 「$title」로 보인다', (tester) async {
      tester.platformDispatcher.localesTestValue = [device];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await tester.pumpWidget(app(view(const Returned(receipt))));
      await tester.pump();
      expect(find.text(title), findsOneWidget);
      expect(find.text(fare), findsOneWidget);
    });
  }

  test('영어의 단수와 복수를 구분한다', () {
    final english = lookupAppLocalizations(const Locale('en'));
    expect(english.judgingBody(1), contains('within 1 second,'));
    expect(english.judgingBody(4), contains('within 4 seconds,'));
  });
}
