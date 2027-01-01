import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/design/design.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/ui/labels.dart';

import 'screens.dart';

/// 접은 플립의 바깥 화면. 공개된 해상도로 어림했다.
const _cover = Size(360, 398);

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    final l10n = lookupAppLocalizations(locale);
    for (final (name, state, words) in [
      ('주행', const Riding(), l10n.ridingEstimatedFare),
      ('반납 완료', const Returned(discounted), l10n.returnedTotal),
      // 시험용 글꼴은 영어가 실제보다 넓어 한국어로만 본다.
      if (locale.languageCode == 'ko') ('못 보낸 반납', unsent, l10n.unsentPhoto),
    ]) {
      testWidgets('$locale $name: 낮은 창에서도 꼭 볼 것이 첫 화면에 있다', (tester) async {
        tester.view
          ..physicalSize = _cover
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(app(view(state), locale: locale));
        await settleScreen(tester);
        await tester.pump(const Duration(seconds: 2));
        final button = tester.getRect(find.byType(MainButton));
        expect(button.bottom, lessThanOrEqualTo(_cover.height));
        final shown = tester.getRect(find.text(words));
        expect(shown.bottom, lessThanOrEqualTo(button.top));
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('낮은 창에서도 밀면 고장 신고를 누를 수 있다', (tester) async {
    tester.view
      ..physicalSize = _cover
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      app(view(const Riding()), locale: const Locale('ko')),
    );
    await settleScreen(tester);
    final fault = find.widgetWithText(MapPill, '고장 신고');
    await tester.ensureVisible(fault);
    await tester.pump();
    expect(fault.hitTestable(), findsOne);
    await tester.pumpWidget(const SizedBox());
  });
}
