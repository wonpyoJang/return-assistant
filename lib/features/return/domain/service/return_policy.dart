import '../value_object/decision.dart';
import '../value_object/verdict.dart';

/// 출시 단계. 뒤로 갈수록 AI가 이용자에게 끼치는 영향이 커진다.
enum RolloutStage {
  /// 섀도 모드. 판정만 하고 이용자에게 알리지 않는다.
  shadow,

  /// 옮겨 달라고 하지만 건너뛸 수 있다.
  advise,

  /// 한 번은 옮기고 다시 찍어야 한다.
  enforce,
}

/// AI가 틀리거나 멈춰도 반납은 끝나야 한다.
/// 그래서 막는 경우는 하나뿐이고, 나머지는 모두 통과시킨다.
class ReturnPolicy {
  const ReturnPolicy({
    this.stage = RolloutStage.advise,
    this.minConfidence = 0.9,
    this.maxRetakes = 1,
  });

  final RolloutStage stage;
  final double minConfidence;
  final int maxRetakes;

  /// 문제가 보이면 이용자에게 말할 수 있는 사진인지.
  bool mayAsk({required int retakes}) =>
      stage != RolloutStage.shadow && retakes < maxRetakes;

  /// 주차 점수를 매길 때 쓰는, 사진에서 확인된 문제. 문제가 없으면 비어 있고,
  /// 점수를 매길 만큼 알지 못하면 null이다.
  Set<ParkingIssue>? confirmedIssues(Verdict? verdict) =>
      verdict == null ||
          verdict.confidence < minConfidence ||
          verdict.issue?.needsMove == false ||
          stage == RolloutStage.shadow
      ? null
      : verdict.issues;

  /// 카메라가 고장 나 사진을 못 찍은 사람도 반납은 할 수 있어야 한다.
  Decision decide(
    Verdict? verdict, {
    required int retakes,
    bool hasPhoto = true,
  }) {
    if (!hasPhoto) return const Accept(review: ReviewReason.noPhoto);
    if (verdict == null) return const Accept(review: ReviewReason.noAnswer);
    if (verdict.confidence < minConfidence) {
      return const Accept(review: ReviewReason.unsure);
    }
    final issue = verdict.issue;
    if (issue == null) {
      return Accept(review: verdict.watched ? ReviewReason.watched : null);
    }
    if (stage == RolloutStage.shadow) {
      return const Accept(review: ReviewReason.shadow);
    }
    if (retakes >= maxRetakes) {
      return const Accept(review: ReviewReason.stillBlocked);
    }
    return AskToMove(
      issue,
      others: verdict.others,
      canSkip: stage == RolloutStage.advise,
    );
  }
}
