import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/return/application/use_case/check_parking.dart';
import 'package:return_assistant/features/return/infrastructure/fake/no_notice.dart';
import 'package:return_assistant/features/return/domain/entity/parking_photo.dart';
import 'package:return_assistant/features/return/domain/interface/port/parking_judge.dart';
import 'package:return_assistant/features/return/domain/service/return_policy.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';

class _Judge implements ParkingJudge {
  _Judge(this.seconds);
  final int seconds;

  @override
  Future<JudgeResult> judge(ParkingPhoto photo) => Future.delayed(
    Duration(seconds: seconds),
    () => const Ok(Verdict(issues: {ParkingIssue.road}, confidence: 1)),
  );
}

class _Notice extends NoNotice {
  Set<ParkingIssue>? entrusted;

  @override
  void entrust(String photoId, Set<ParkingIssue> issues) => entrusted = issues;
}

void main() {
  late _Notice notice;
  setUp(() => notice = _Notice());

  (Decision?, bool) after(
    int seconds, {
    int retakes = 0,
    RolloutStage stage = RolloutStage.advise,
  }) {
    Decision? decision;
    late CheckParking check;
    fakeAsync((time) {
      check = CheckParking(
        judge: _Judge(seconds),
        policy: () => ReturnPolicy(stage: stage),
        notice: notice,
        onLate: (_) {},
        onUnexpected: (error, _) => fail('$error'),
      );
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

  test('4초가 지나야 규칙이 옮겨 달라고 할 문제를 맡긴다', () {
    after(3);
    expect(notice.entrusted, isNull);
    after(5);
    expect(notice.entrusted, ParkingIssue.values.toSet());
  });

  test('규칙이 부탁하지 않을 반납은 맡길 문제가 없다', () {
    after(5, retakes: 1);
    expect(notice.entrusted, isEmpty);
    after(5, stage: RolloutStage.shadow);
    expect(notice.entrusted, isEmpty);
  });
}
