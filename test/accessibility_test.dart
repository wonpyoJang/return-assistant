import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/value_object/server_answer.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/features/return/ui/answer/answer_bar.dart';
import 'package:return_assistant/features/return/ui/answer/notice_banner.dart';
import 'package:return_assistant/features/return/ui/camera/phone_camera.dart';
import 'package:return_assistant/features/return/ui/labels.dart';
import 'package:return_assistant/features/return/ui/return_view.dart';

import 'screens.dart';

/// 아이폰의 「더 큰 텍스트」를 끝까지 올린 값에 가깝다.
const largestText = 3.1;

Widget answerBar() => AnswerBar(
  answer: const Judged('left side', seconds: 2, photoId: 'shot'),
  onOpinion: (_, {required right}) async => true,
);

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: 글자를 가장 크게 해도 넘치지 않는다', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final screens = {
        for (final state in states) '$state': view(state),
        'answer': Align(alignment: Alignment.bottomCenter, child: answerBar()),
        'notice': NoticeBanner(ParkingIssue.tactilePaving, onClose: () {}),
        'late card': view(waiting, lateIssue: ParkingIssue.tactilePaving),
        // 테스트에는 카메라가 없어 카메라를 못 여는 화면이 나온다.
        'no camera': PhoneCamera(
          step: (
            secondsLeft: 20,
            covered: false,
            onPhoto: (_) {},
            onCloseGuide: () {},
            onCancel: () {},
          ),
        ),
      };
      for (final MapEntry(key: name, value: screen) in screens.entries) {
        await tester.pumpWidget(
          app(screen, locale: locale, textScale: largestText),
        );
        await tester.pump();
        await tester.pump();
        expect(tester.takeException(), isNull, reason: name);
      }
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('글자가 가장 커도 옮기라는 안내가 버튼에 가리지 않는다', (tester) async {
    tester.view
      ..physicalSize = const Size(393, 852)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      app(
        view(const NeedsMove(ParkingIssue.tactilePaving, canSkip: true)),
        locale: const Locale('ko'),
        textScale: largestText,
      ),
    );
    final button = tester.getRect(find.byType(FilledButton));
    expect(find.byType(FilledButton).hitTestable(), findsOneWidget);
    expect(find.byType(TextButton).hitTestable(), findsOneWidget);
    // 글만 밀리고 버튼은 그대로 있어, 끝까지 내리면 안내가 다 보인다.
    await tester.drag(findWords('옮겨 주세요'), const Offset(0, -900));
    await tester.pump();
    final guide = tester.getRect(findWords('옮겨 주세요'));
    expect(guide.bottom, lessThanOrEqualTo(button.top));
    expect(tester.getRect(find.byType(FilledButton)), button);
  });

  testWidgets('누를 곳이 충분히 크고 이름이 있다', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final screen in [
      for (final state in states) view(state),
      answerBar(),
      view(waiting, lateIssue: ParkingIssue.tactilePaving),
      NoticeBanner(ParkingIssue.tactilePaving, onClose: () {}),
    ]) {
      await tester.pumpWidget(app(screen));
      await tester.pump();
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }
    await tester.pumpWidget(const SizedBox());
    semantics.dispose();
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: 글자가 가장 커도 지도 위의 고장 신고를 누를 수 있다', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(view(const Riding()), locale: locale, textScale: largestText),
      );
      final report = find.byIcon(Icons.build_outlined);
      await tester.ensureVisible(report);
      await tester.pump();
      expect(report.hitTestable(), findsOneWidget);
      expect(find.byIcon(Icons.replay), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('저절로 바뀐 화면을 스크린 리더가 읽는다', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final (state, text) in [
      (const NeedsMove(ParkingIssue.tactilePaving, canSkip: true), '점자블록'),
      (const Sending(failures: 1), '통신이 끊겨'),
      (const Returned(receipt), '반납 완료'),
      (const Riding(stopped: StoppedReturn.timedOut), '시간'),
    ]) {
      await tester.pumpWidget(app(view(state), locale: const Locale('ko')));
      await settleScreen(tester);
      final live = find.semantics.byPredicate(
        (node) => node.flagsCollection.isLiveRegion,
      );
      expect(live, findsOne, reason: '$state');
      expect(live.evaluate().single.label, contains(text), reason: '$state');
    }
    await tester.pumpWidget(const SizedBox());
    semantics.dispose();
  });

  testWidgets('이용 중에는 분이 바뀔 때마다 읽지 않는다', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app(view(const Riding())));
    expect(
      find.semantics.byPredicate((node) => node.flagsCollection.isLiveRegion),
      findsNothing,
    );
    await tester.pumpWidget(const SizedBox());
    semantics.dispose();
  });

  testWidgets('옮겨야 할 때와 반납이 끝났을 때 진동으로 알린다', (tester) async {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments);
        }
        return null;
      },
    );
    final still = StillReturn(const Judging());
    await tester.pumpWidget(
      app(
        withReturn(
          still,
          ReturnView(
            startedAt: DateTime.now(),
            fareRule: FakeServer.fareRule,
            camera: (_) => const SizedBox(),
            onReportFault: () {},
          ),
        ),
      ),
    );
    for (final state in <ReturnState>[
      const NeedsMove(ParkingIssue.road, canSkip: true),
      const NeedsMove(ParkingIssue.fallen, canSkip: true),
      const Sending(),
      const Sending(failures: 1),
      const Returned(receipt),
    ]) {
      still.show(state);
      await tester.pump();
    }
    expect(haptics, [
      'HapticFeedbackType.warningNotification',
      'HapticFeedbackType.successNotification',
    ]);
  });
}
