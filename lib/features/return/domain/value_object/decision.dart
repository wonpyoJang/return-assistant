import 'package:equatable/equatable.dart';

import 'verdict.dart';

/// 통과시켰지만 잘 세웠다고 말할 수 없는 까닭.
enum ReviewReason {
  noPhoto,
  noAnswer,
  unsure,
  shadow,
  watched,
  skipped,
  stillBlocked,
}

sealed class Decision extends Equatable {
  const Decision();
}

class Accept extends Decision {
  const Accept({this.review});
  final ReviewReason? review;

  @override
  List<Object?> get props => [review];
}

class AskToMove extends Decision {
  const AskToMove(this.issue, {required this.canSkip, this.others = const {}});
  final ParkingIssue issue;
  final Set<ParkingIssue> others;
  final bool canSkip;

  @override
  List<Object?> get props => [issue, others, canSkip];
}
