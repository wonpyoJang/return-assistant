import 'package:equatable/equatable.dart';

import 'verdict.dart';

/// 사람이 다시 봐야 하는 까닭.
enum ReviewReason { noAnswer, unsure, shadow, skipped, stillBlocked }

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
  const AskToMove(this.issue, {required this.canSkip});
  final ParkingIssue issue;
  final bool canSkip;

  @override
  List<Object?> get props => [issue, canSkip];
}
