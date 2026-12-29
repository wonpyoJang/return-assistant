import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/connection/connection.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/features/return/ui/labels.dart';

import 'screens.dart';

const _offline = '인터넷이 끊겼지만 반납할 수 있어요';

void main() {
  late FakeServer phone;
  setUp(() => phone = FakeServer()..network = Network.offline);

  Widget riding([StoppedReturn? stopped]) => ProviderScope(
    overrides: [connectionProvider.overrideWithValue(phone)],
    child: view(Riding(stopped: stopped)),
  );

  testWidgets('끊기면 알리고 돌아오면 지운다. 반납은 늘 누를 수 있다', (tester) async {
    await tester.pumpWidget(app(riding(), locale: const Locale('ko')));
    await settleScreen(tester);
    expect(find.text(_offline), findsOneWidget);
    expect(find.text('주행 종료하기').hitTestable(), findsOneWidget);
    phone.network = Network.normal;
    await settleScreen(tester);
    expect(find.text(_offline), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('끊김을 알려도 예상 요금이 가려지지 않는다', (tester) async {
    // 웹 데모의 휴대폰 틀과 같은 크기.
    tester.view
      ..physicalSize = const Size(344, 704)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(riding(), locale: const Locale('ko')));
    await settleScreen(tester);
    expect(find.text('예상 요금').hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final locale in AppLocalizations.supportedLocales) {
    for (final scale in [1.0, 1.6, 3.1]) {
      testWidgets('$locale: 좁은 화면에서 글자가 $scale배여도 넘치지 않는다', (tester) async {
        tester.view
          ..physicalSize = const Size(320, 568)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          app(riding(StoppedReturn.timedOut), locale: locale, textScale: scale),
        );
        await settleScreen(tester);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
