import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/return_state.dart';

import 'screens.dart';

void main() {
  final startedAt = DateTime.utc(2026, 12, 28, 9);
  for (final (ridden, title, fare) in [
    (Duration.zero, '1분 이용 중', '1,450원'),
    (const Duration(seconds: 60), '1분 이용 중', '1,450원'),
    (const Duration(seconds: 61), '2분 이용 중', '1,700원'),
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
        expect(find.textContaining(fare), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });
    });
  }
}
