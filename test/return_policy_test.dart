import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/domain/service/return_policy.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';

void main() {
  const issue = ParkingIssue.tactilePaving;
  const sure = Verdict(issues: {issue}, confidence: 0.95);

  test('답이 없으면 통과시키고 사람이 본다', () {
    final d = const ReturnPolicy().decide(null, retakes: 0);
    expect((d as Accept).review, ReviewReason.noAnswer);
  });

  test('사진을 못 찍었으면 어느 단계에서 몇 번째여도 통과시킨다', () {
    for (final stage in RolloutStage.values) {
      for (final retakes in [0, 1]) {
        final d = ReturnPolicy(
          stage: stage,
        ).decide(null, retakes: retakes, hasPhoto: false);
        expect((d as Accept).review, ReviewReason.noPhoto);
      }
    }
  });

  test('기준에 딱 맞는 확신이면 문제를 알린다', () {
    const edge = Verdict(issues: {issue}, confidence: 0.9);
    expect(const ReturnPolicy().decide(edge, retakes: 0), isA<AskToMove>());
  });

  test('확신이 모자라면 문제가 보여도 막지 않는다', () {
    const unsure = Verdict(issues: {issue}, confidence: 0.89);
    final d = const ReturnPolicy().decide(unsure, retakes: 0);
    expect((d as Accept).review, ReviewReason.unsure);
  });

  test('섀도 모드 단계에서는 이용자에게 알리지 않는다', () {
    const policy = ReturnPolicy(stage: RolloutStage.shadow);
    final d = policy.decide(sure, retakes: 0);
    expect((d as Accept).review, ReviewReason.shadow);
  });

  test('안내 단계는 건너뛸 수 있고, 옮기기 단계는 없다', () {
    const advise = ReturnPolicy();
    const enforce = ReturnPolicy(stage: RolloutStage.enforce);
    expect((advise.decide(sure, retakes: 0) as AskToMove).canSkip, isTrue);
    expect((enforce.decide(sure, retakes: 0) as AskToMove).canSkip, isFalse);
  });

  test('함께 보인 문제도 알려, 하나만 고쳐 또 걸리지 않게 한다', () {
    const many = Verdict(
      issues: {
        ParkingIssue.fallen,
        ParkingIssue.noVehicle,
        ParkingIssue.road,
        issue,
      },
      confidence: 0.95,
    );
    expect(
      const ReturnPolicy().decide(many, retakes: 0),
      const AskToMove(
        issue,
        others: {ParkingIssue.road, ParkingIssue.fallen},
        canSkip: true,
      ),
    );
  });

  test('어느 단계든 두 번째 사진은 반드시 통과한다', () {
    for (final stage in RolloutStage.values) {
      final d = ReturnPolicy(stage: stage).decide(sure, retakes: 1);
      expect(d, isA<Accept>(), reason: stage.name);
    }
  });
}
