import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/router.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';

import 'demo.dart';

void main() {
  late Demo demo;
  setUp(() => demo = Demo());

  Future<void> photograph(WidgetTester tester) async {
    await demo.tap(tester, '주행 종료하기');
    await tester.tap(find.byTooltip('안내 닫고 촬영하기'));
    await demo.settle(tester);
    await tester.tap(find.byTooltip('사진 찍기'));
    for (var i = 0; i < 3; i++) {
      await demo.settle(tester);
    }
  }

  testWidgets('앱을 껐다 켜도 앞 반납의 주차 기록이 남는다', (tester) async {
    await demo.open(tester);
    await photograph(tester);
    expect(find.textContaining('반납 완료'), findsOneWidget);
    await demo.tap(tester, '앱 끄기');
    await demo.tap(tester, '앱 다시 켜기');
    openParkings(tester.element(find.text('주행 종료하기')));
    await demo.settle(tester);
    expect(find.text('내 주차'), findsOneWidget, reason: '기록이 없으면 이 제목도 없다');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('꺼진 앱에서 새로 타면 끝내지 못한 반납을 잇지 않는다', (tester) async {
    await demo.open(tester);
    demo.server.network = Network.offline;
    await photograph(tester);
    await demo.tap(tester, '앱 끄기');
    expect(
      await demo.drafts.load(),
      isA<ReturnDraft>().having((it) => it.step, 'step', DraftStep.sending),
    );
    await demo.tap(tester, '새로 타기');
    expect(find.text('주행 종료하기'), findsOneWidget);
    expect(await demo.drafts.load(), isNull);
    expect(demo.server.charges, 0);
    await tester.pumpWidget(const SizedBox());
  });
}
