import 'parking_judge.dart';

/// 출시 단계. 뒤로 갈수록 AI가 이용자에게 끼치는 영향이 커진다.
enum RolloutStage {
  shadow('몰래 판정'),
  advise('안내만'),
  enforce('한 번은 옮기기');

  const RolloutStage(this.label);
  final String label;
}

enum ReviewReason {
  noAnswer('AI가 제때 답하지 못함'),
  unsure('AI가 확신하지 못함'),
  shadow('몰래 판정 단계'),
  skipped('이용자가 그대로 반납'),
  stillBlocked('다시 찍어도 같은 판정');

  const ReviewReason(this.label);
  final String label;
}

sealed class Decision {
  const Decision();
}

class Accept extends Decision {
  const Accept({this.review});
  final ReviewReason? review;
}

class AskToMove extends Decision {
  const AskToMove(this.issue, {required this.canSkip});
  final ParkingIssue issue;
  final bool canSkip;
}

/// AI가 틀리거나 멈춰도 반납은 끝나야 한다.
/// 그래서 막는 경우는 하나뿐이고, 나머지는 모두 통과시켜 사람이 본다.
class ReturnPolicy {
  const ReturnPolicy({
    this.stage = RolloutStage.advise,
    this.minConfidence = 0.9,
    this.maxRetakes = 1,
  });

  final RolloutStage stage;
  final double minConfidence;
  final int maxRetakes;

  Decision decide(Verdict? verdict, {required int retakes}) {
    if (verdict == null) return const Accept(review: ReviewReason.noAnswer);
    if (verdict.confidence < minConfidence) {
      return const Accept(review: ReviewReason.unsure);
    }
    final issue = verdict.issue;
    if (issue == null) return const Accept();
    if (stage == RolloutStage.shadow) {
      return const Accept(review: ReviewReason.shadow);
    }
    if (retakes >= maxRetakes) {
      return const Accept(review: ReviewReason.stillBlocked);
    }
    return AskToMove(issue, canSkip: stage == RolloutStage.advise);
  }
}
