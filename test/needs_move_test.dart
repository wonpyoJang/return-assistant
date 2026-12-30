import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/design/components/warning_sign.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/ui/parts/pictures.dart';

import 'screens.dart';

void main() {
  Future<void> show(WidgetTester tester, NeedsMove state) =>
      tester.pumpWidget(app(view(state), locale: const Locale('ko')));

  for (final (issue, button, paused) in [
    (ParkingIssue.road, '옮겼어요, 다시 찍기', '옮기는 동안'),
    (ParkingIssue.fallen, '세웠어요, 다시 찍기', '세우는 동안'),
    (ParkingIssue.noVehicle, '다시 찍기', '다시 찍는 동안'),
  ]) {
    testWidgets('${issue.name}: 버튼이 안내한 일과 같은 말을 한다', (tester) async {
      await show(tester, NeedsMove(issue, canSkip: true));
      expect(find.text(button), findsOneWidget);
      expect(find.textContaining(paused), findsOneWidget);
      expect(find.textContaining('이것도 함께'), findsNothing);
    });
  }

  testWidgets('문제가 여럿이면 나머지도 한 줄로 알린다', (tester) async {
    await show(
      tester,
      const NeedsMove(
        ParkingIssue.tactilePaving,
        others: {ParkingIssue.road, ParkingIssue.fallen},
        canSkip: true,
      ),
    );
    expect(find.text('점자블록을 막고 있어요'), findsOneWidget);
    expect(find.textContaining('이것도 함께 고쳐 주세요: 차도, 쓰러짐'), findsOneWidget);
  });

  testWidgets('앱이 모르는 문제는 경고 그림과 묶음의 말로 안내한다', (tester) async {
    for (final (issue, title, button) in [
      (ParkingIssue.otherPlace, '다른 사람이 지나갈 자리를\n막고 있어요', '옮겼어요, 다시 찍기'),
      (ParkingIssue.otherPosture, '바르게 서 있지 않아요', '세웠어요, 다시 찍기'),
      (ParkingIssue.otherPhoto, '사진을 다시 찍어 주세요', '다시 찍기'),
    ]) {
      await show(tester, NeedsMove(issue, canSkip: true));
      expect(find.byType(WarningSign), findsOneWidget);
      expect(find.text(title), findsOneWidget);
      expect(find.text(button), findsOneWidget);
    }
  });

  testWidgets('문제마다 다른 그림을 보인다', (tester) async {
    final scenes = <IssueScene>{};
    final known = ParkingIssue.values.where((issue) => issue.code != null);
    for (final issue in known) {
      await show(tester, NeedsMove(issue, canSkip: true));
      scenes.add(tester.widget<IssuePicture>(find.byType(IssuePicture)).scene);
    }
    expect(scenes, hasLength(known.length));
  });
}
