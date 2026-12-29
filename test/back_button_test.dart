import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/value_object/receipt.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';

import 'demo.dart';
import 'screens.dart';

/// 안드로이드의 뒤로 가기. 처리하지 않으면 앱 밖으로 나간다.
void main() {
  for (final closesGuide in [false, true]) {
    final step = closesGuide ? '촬영하다' : '촬영 안내에서';
    testWidgets('$step 뒤로 가면 반납을 그만두고 계속 탄다', (tester) async {
      final demo = Demo();
      await demo.open(tester);
      await demo.tap(tester, '주행 종료하기');
      if (closesGuide) {
        await tester.tap(find.byTooltip('안내 닫고 촬영하기'));
        await demo.settle(tester);
      }
      expect(await tester.binding.handlePopRoute(), isTrue);
      await demo.settle(tester);
      expect(find.text('주행 종료하기').hitTestable(), findsOneWidget);
      expect(demo.server.requests, 0);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final (name, state, stays) in <(String, ReturnState, bool)>[
    ('주행', const Riding(), false),
    ('판정을 기다릴 때', const Judging(), true),
    (
      '옮겨 달라고 할 때',
      const NeedsMove(ParkingIssue.tactilePaving, canSkip: true),
      true,
    ),
    ('보낼 때', const Sending(), true),
    ('보내지 못했을 때', const Sending(failures: 1), true),
    (
      '반납을 마쳤을 때',
      const Returned(Receipt(minutes: 1, fare: 1000, discount: 0)),
      false,
    ),
  ]) {
    testWidgets('$name 뒤로 가면 ${stays ? '그대로 있다' : '앱을 나간다'}', (tester) async {
      await tester.pumpWidget(app(view(state)));
      await tester.pump();
      expect(await tester.binding.handlePopRoute(), stays);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
