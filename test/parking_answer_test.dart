import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';

import 'screens.dart';

void main() {
  const korean = Locale('ko');
  final praise = find.text('잘 세웠어요!');

  testWidgets('잘 세웠다는 답이 온 반납만 칭찬한다', (tester) async {
    for (final state in states.whereType<Returned>()) {
      await tester.pumpWidget(app(view(state), locale: korean));
      await tester.pump(const Duration(seconds: 2));
      final good = state.review == null && !state.waiting;
      expect(praise, good ? findsOneWidget : findsNothing, reason: '$state');
    }
  });

  testWidgets('AI가 본 문제를 알리지 않을 때는 끝났다고만 말한다', (tester) async {
    for (final review in [ReviewReason.watched, ReviewReason.shadow]) {
      final state = Returned(receipt, review: review);
      await tester.pumpWidget(app(view(state), locale: korean));
      await settleScreen(tester);
      expect(find.text('반납은 끝났으니 가셔도 돼요'), findsOneWidget);
      expect(find.text('한 번 더 확인할게요'), findsNothing, reason: '$review');
    }
  });

  testWidgets('AI의 답을 못 받았으면 반납됐다는 말을 앞세운다', (tester) async {
    const state = Returned(receipt, review: ReviewReason.noAnswer);
    await tester.pumpWidget(app(view(state), locale: korean));
    await settleScreen(tester);
    expect(find.text('반납했어요'), findsOneWidget);
    expect(find.text('이제 가셔도 돼요'), findsOneWidget);
    expect(find.text('사진을 아직 확인하지 못했어요'), findsOneWidget);
    expect(praise, findsNothing);
  });

  testWidgets('사진 없이 반납했으면 그렇다고 말하고 사진을 확인한다고 하지 않는다', (tester) async {
    const state = Returned(receipt, review: ReviewReason.noPhoto);
    await tester.pumpWidget(app(view(state), locale: korean));
    await settleScreen(tester);
    expect(find.text('반납했어요'), findsOneWidget);
    expect(find.text('사진 없이 반납했어요'), findsOneWidget);
    expect(find.textContaining('확인'), findsOneWidget, reason: '확인 버튼만');
  });

  testWidgets('답을 기다리다 칭찬으로 바뀌어도 요금은 그 자리에 있다', (tester) async {
    final still = StillReturn(waiting);
    await tester.pumpWidget(app(view(waiting, still: still), locale: korean));
    await settleScreen(tester);
    expect(find.text('사진을 보고 있어요'), findsOneWidget);
    final fare = tester.getTopLeft(find.text('총 결제 금액'));

    still.show(const Returned(receipt));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(praise, findsOneWidget);
    expect(tester.getTopLeft(find.text('총 결제 금액')), fare);
  });

  testWidgets('「동작 줄이기」를 켜면 칭찬이 움직이지 않고 바로 보인다', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(app(view(const Returned(receipt)), locale: korean));
    final shown = tester.widget<FadeTransition>(
      find.ancestor(of: praise, matching: find.byType(FadeTransition)).first,
    );
    expect(shown.opacity.value, 1);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
