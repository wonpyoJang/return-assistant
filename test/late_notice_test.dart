import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/domain/parking_judge.dart';
import 'package:return_assistant/ui/notice_banner.dart';

void main() {
  testWidgets('알림은 문제와 할 일을 말하고 닫을 수 있다', (tester) async {
    var closed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: NoticeBanner(
          ParkingIssue.tactilePaving,
          onClose: () => closed = true,
        ),
      ),
    );
    expect(find.text('점자블록을 막고 있어요'), findsOneWidget);
    expect(find.text('아직 근처라면 점자블록 밖으로 옮겨 주세요. 요금은 더 늘지 않아요.'), findsOneWidget);
    await tester.tap(find.byTooltip('알림 닫기'));
    expect(closed, isTrue);
  });
}
