import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/return/application/check_parking.dart';
import 'package:return_assistant/features/return/domain/entity/parking_photo.dart';
import 'package:return_assistant/features/return/domain/port/parking_judge.dart';
import 'package:return_assistant/features/return/domain/service/return_policy.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';

class _Judge implements ParkingJudge {
  _Judge(this.seconds);
  final int seconds;

  @override
  Future<JudgeResult> judge(ParkingPhoto photo) => Future.delayed(
    Duration(seconds: seconds),
    () => const Ok(Verdict(issue: ParkingIssue.road, confidence: 1)),
  );
}

void main() {
  (Decision?, bool) after(int seconds, {int retakes = 0}) {
    Decision? decision;
    late CheckParking check;
    fakeAsync((time) {
      check = CheckParking(judge: _Judge(seconds), policy: ReturnPolicy.new);
      check(
        const ParkingPhoto('photo'),
        retakes: retakes,
      ).then((value) => decision = value);
      time.elapse(CheckParking.judgeTimeout);
    });
    return (decision, check.mayNotify);
  }

  test('제때 온 답은 규칙이 정한 대로 부탁한다', () {
    final (decision, mayNotify) = after(3);
    expect((decision! as AskToMove).issue, ParkingIssue.road);
    expect(mayNotify, isFalse);
  });

  test('4초가 지나면 통과시키고 늦은 답을 기다린다', () {
    final (decision, mayNotify) = after(5);
    expect((decision! as Accept).review, ReviewReason.noAnswer);
    expect(mayNotify, isTrue);
  });

  test('이미 한 번 부탁한 반납은 늦은 답을 기다리지 않는다', () {
    final (_, mayNotify) = after(5, retakes: 1);
    expect(mayNotify, isFalse);
  });
}
