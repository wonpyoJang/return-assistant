import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/design/tokens/colors.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/ui/answer/notice_banner.dart';

import 'korean_app.dart';
import 'screens.dart';

void main() {
  testWidgets('알림은 문제와 할 일을 말하고 닫을 수 있다', (tester) async {
    var closed = false;
    await tester.pumpWidget(
      koreanApp(
        NoticeBanner(ParkingIssue.tactilePaving, onClose: () => closed = true),
      ),
    );
    expect(find.text('점자블록을 막고 있어요'), findsOneWidget);
    expect(
      find.text('아직 근처라면 점자블록 밖으로 옮겨 주세요.\n요금은 더 늘지 않아요.'),
      findsOneWidget,
    );
    await tester.tap(find.text('확인했어요'));
    expect(closed, isTrue);
  });

  testWidgets('답이 오면 화면 위에 띄우고, 가장 큰 글자에서도 닫을 수 있다', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var pressed = 0;
    Future<void> show(ParkingIssue? issue) => tester.pumpWidget(
      app(
        NoticeOverlay(
          issue: issue,
          builder: (seenIssue) => TextButton(
            onPressed: () => pressed++,
            child: Text(seenIssue?.name ?? '새로 타기'),
          ),
        ),
        locale: const Locale('ko'),
        textScale: 3.1,
      ),
    );
    await show(null);
    await tester.tap(find.text('새로 타기'));
    expect(pressed, 1);

    await show(ParkingIssue.crosswalk);
    await tester.pumpAndSettle();
    expect(find.text('횡단보도 앞을 막고 있어요'), findsOneWidget);
    expect(find.text('새로 타기'), findsOneWidget);
    final close = find.text('확인했어요');
    await tester.ensureVisible(close);
    await tester.tap(close);
    await tester.pump();
    expect(find.byType(NoticeBanner), findsNothing);
    expect(find.text('crosswalk'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await show(null);
    await show(ParkingIssue.crosswalk);
    expect(find.byType(NoticeBanner), findsOneWidget);
  });

  for (final issue in ParkingIssue.values) {
    testWidgets('${issue.name}: 제때 온 답도 늦은 답과 같은 노란색이다', (tester) async {
      Finder yellow() => find.byWidgetPredicate(
        (widget) => switch (widget) {
          Container(decoration: BoxDecoration(:final color)) =>
            color == DesignColors.warning,
          _ => false,
        },
      );
      const korean = Locale('ko');
      final asked = NeedsMove(issue, canSkip: true);
      for (final screen in [view(asked), view(waiting, lateIssue: issue)]) {
        await tester.pumpWidget(app(screen, locale: korean));
        await settleScreen(tester);
        expect(yellow(), findsOneWidget);
      }
    });
  }

  testWidgets('기기가 없으면 반납이 끝났다고 먼저 말한다', (tester) async {
    await tester.pumpWidget(
      koreanApp(NoticeBanner(ParkingIssue.noVehicle, onClose: () {})),
    );
    expect(find.textContaining('반납은 끝났어요'), findsOneWidget);
  });

  testWidgets('배너를 닫아도 할 일은 완료 화면에 남는다', (tester) async {
    await tester.pumpWidget(
      app(
        view(waiting, lateIssue: ParkingIssue.road),
        locale: const Locale('ko'),
      ),
    );
    expect(find.text('차도에 세워져 있어요'), findsOneWidget);
    expect(find.textContaining('보도 가장자리로 옮겨 주세요'), findsOneWidget);
    expect(find.text('늦게 문제가 보이면 알림을 드릴게요.'), findsNothing);
  });
}
