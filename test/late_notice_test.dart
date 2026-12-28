import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/domain/parking_judge.dart';
import 'package:return_assistant/ui/notice_banner.dart';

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
    expect(find.text('아직 근처라면 점자블록 밖으로 옮겨 주세요. 요금은 더 늘지 않아요.'), findsOneWidget);
    await tester.tap(find.byTooltip('알림 닫기'));
    expect(closed, isTrue);
  });

  testWidgets('답이 오면 화면 위에 띄우고, 가장 큰 글자에서도 닫을 수 있다', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final notice = ValueNotifier<ParkingIssue?>(null);
    addTearDown(notice.dispose);
    var pressed = 0;
    await tester.pumpWidget(
      app(
        NoticeOverlay(
          notice: notice,
          child: TextButton(
            onPressed: () => pressed++,
            child: const Text('새로 타기'),
          ),
        ),
        locale: const Locale('ko'),
        textScale: 3.1,
      ),
    );
    await tester.tap(find.text('새로 타기'));
    expect(pressed, 1);

    notice.value = ParkingIssue.crosswalk;
    await tester.pump();
    expect(find.text('횡단보도 앞을 막고 있어요'), findsOneWidget);
    final close = find.byTooltip('알림 닫기');
    await tester.ensureVisible(close);
    await tester.tap(close);
    await tester.pump();
    expect(find.byType(NoticeBanner), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
