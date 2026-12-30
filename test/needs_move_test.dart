import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/pictures.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';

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

  testWidgets('문제마다 다른 그림을 보인다', (tester) async {
    final scenes = <IssueScene>{};
    for (final issue in ParkingIssue.values) {
      await show(tester, NeedsMove(issue, canSkip: true));
      scenes.add(tester.widget<IssuePicture>(find.byType(IssuePicture)).scene);
    }
    expect(scenes, hasLength(ParkingIssue.values.length));
  });
}
