import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';

import 'screens.dart';

void main() {
  final startedAt = DateTime.utc(2026, 12, 28, 9);
  for (final (ridden, title, fare, discount) in [
    (Duration.zero, '1분 이용 중', '1,000원', '-450원'),
    (const Duration(seconds: 60), '1분 이용 중', '1,000원', '-450원'),
    (const Duration(minutes: 13), '13분 이용 중', '1,750원', '-2,700원'),
  ]) {
    testWidgets('$ridden 탔을 때 예상 요금이 결제될 요금과 같다', (tester) async {
      await withClock(Clock.fixed(startedAt.add(ridden)), () async {
        await tester.pumpWidget(
          app(
            view(const Riding(), startedAt: startedAt),
            locale: const Locale('ko'),
          ),
        );
        await tester.pump();
        expect(find.text(title), findsOneWidget);
        expect(find.text(fare), findsOneWidget);
        expect(find.text(discount), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });
    });
  }

  testWidgets('작은 화면에서 돌아온 까닭이 길어도 주행 종료 버튼은 보인다', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      app(
        view(const Riding(stopped: StoppedReturn.timedOut)),
        locale: const Locale('ko'),
        textScale: 1.3,
      ),
    );
    expect(find.text('주행 종료하기').hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
