import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/application/return_cubit.dart';
import 'package:return_assistant/features/return/application/return_state.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/features/return/ui/return_view.dart';

import 'screens.dart';

enum _Move { fromRight, toRight, atOnce }

void main() {
  const move = NeedsMove(ParkingIssue.road, canSkip: true);
  for (final (name, before, now, expected) in [
    ('반납을 누르면', const Riding(), const ReadingGuide(), _Move.fromRight),
    ('촬영을 그만두면', const Shooting(20), const Riding(), _Move.toRight),
    ('안내를 닫으면', const ReadingGuide(), const Shooting(20), _Move.atOnce),
    ('사진을 찍으면', const Shooting(20), const Judging(), _Move.atOnce),
    ('옮기라는 답이 오면', const Judging(), move, _Move.atOnce),
    ('판정이 끝나면', const Judging(), const Sending(), _Move.atOnce),
    ('전송에 실패하면', const Sending(), const Sending(failures: 1), _Move.atOnce),
    ('반납이 끝나면', const Sending(), const Returned(receipt), _Move.fromRight),
    ('새로 타면', const Returned(receipt), const Riding(), _Move.toRight),
  ]) {
    testWidgets('$name 화면이 ${expected.name}로 바뀐다', (tester) async {
      final cubit = StillCubit(before);
      addTearDown(cubit.close);
      await tester.pumpWidget(
        app(
          BlocProvider<ReturnCubit>.value(
            value: cubit,
            child: ReturnView(
              startedAt: DateTime.now(),
              fareRule: FakeServer.fareRule,
              camera: (_) => const SizedBox(),
              onReportFault: () {},
              onRideAgain: () {},
            ),
          ),
        ),
      );
      cubit.emit(now);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final moving = find.byWidgetPredicate(
        (widget) => widget is SlideTransition && widget.position.value.dx > 0,
      );
      if (expected == _Move.atOnce) {
        expect(moving, findsNothing);
      } else {
        final screen = tester
            .element(moving)
            .findAncestorWidgetOfExactType<ExcludeFocus>()!;
        expect(screen.excluding, expected == _Move.toRight);
      }
      await tester.pumpWidget(const SizedBox());
    });
  }
}
