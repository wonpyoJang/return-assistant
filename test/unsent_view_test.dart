import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/design/design.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';

import 'screens.dart';

final _draft = ReturnDraft(
  returnId: '3f9a1c20d4e5f60718293a4b5c6d7e8f',
  pressedAt: DateTime(2027, 1, 1, 14, 32),
);

Future<void> _show(
  WidgetTester tester,
  ReturnState state, {
  double textScale = 1,
}) async {
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(() => tester.pumpWidget(const SizedBox()));
  await tester.pumpWidget(
    app(view(state), locale: const Locale('ko'), textScale: textScale),
  );
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  const said = {
    Failure.unreachable: '신호가 잡히는 곳',
    Failure.disconnected: '신호가 잡히는 곳',
    Failure.closed: '신호가 잡히는 곳',
    Failure.insecure: '와이파이 로그인',
    Failure.unreadable: '와이파이 로그인',
  };
  for (final why in Failure.values) {
    testWidgets('${why.name}: 까닭에 맞는 할 일을 알린다', (tester) async {
      await _show(tester, Unsent(_draft, failure: why, failures: 1));
      expect(findWords('끝나지 않았어요'), findsOneWidget);
      expect(findWords(said[why] ?? '서버가 잠시'), findsOneWidget);
      expect(find.textContaining('2:32'), findsOneWidget);
    });
  }

  testWidgets('서버가 받기 전에는 가도 된다고 말하지 않는다', (tester) async {
    for (final resend in Resend.values) {
      for (final why in [null, ...Failure.values]) {
        await _show(tester, Unsent(_draft, failure: why, resend: resend));
        expect(findWords(RegExp('가셔도|끝났')), findsNothing);
      }
    }
  });

  testWidgets('앱을 다시 켜면 사진을 다시 찍지 않아도 된다고 알린다', (tester) async {
    await _show(tester, Unsent(_draft).resending());
    expect(findWords('이어서'), findsOneWidget);
    expect(findWords('다시 찍지 않아도'), findsOneWidget);
  });

  testWidgets('사진이 없으면 저장했다거나 그 사진을 쓴다고 말하지 않는다', (tester) async {
    final resumed = Unsent(
      _draft.sending(photoId: 'photo-1', review: ReviewReason.noPhoto),
    ).resending();
    for (final state in [resumed, resumed.failed(Failure.unreachable)]) {
      await _show(tester, state);
      expect(findWords('찍지 못했어요'), findsOneWidget);
      expect(findWords(RegExp('저장했어요|앞서 찍은')), findsNothing);
    }
  });

  testWidgets('누르고 실패해도 글과 버튼이 움직이지 않는다', (tester) async {
    final first = Unsent(_draft, failure: Failure.unreachable, failures: 1);
    final pressed = first.resending();
    final places = <(Rect, Rect)>[];
    for (final state in [first, pressed, pressed.failed(Failure.unreachable)]) {
      await _show(tester, state);
      places.add((
        tester.getRect(findWords('반납이 아직')),
        tester.getRect(find.byType(MainButton)),
      ));
    }
    expect(places.toSet(), hasLength(1));
    expect(findWords('방금 다시 보냈지만'), findsOneWidget);
  });

  testWidgets('보내는 동안에는 눌리지 않는다', (tester) async {
    await _show(tester, Unsent(_draft).resending());
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    expect(findWords('보내고 있어요'), findsNWidgets(2));
  });

  testWidgets('글자가 커도 결과와 버튼까지 스크롤해 볼 수 있다', (tester) async {
    final state = Unsent(
      _draft,
      failure: Failure.unreachable,
    ).resending().failed(Failure.unreachable);
    await _show(tester, state, textScale: 3.1);
    tester.view.physicalSize = const Size(320, 568);
    await tester.pump();
    for (final thing in [findWords('방금 다시 보냈지만'), find.byType(FilledButton)]) {
      await tester.ensureVisible(thing);
      await tester.pump();
      expect(thing.hitTestable(), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
