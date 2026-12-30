import 'package:equatable/equatable.dart';

import '../../domain/value_object/decision.dart';
import '../../domain/value_object/receipt.dart';
import '../../domain/value_object/verdict.dart';

sealed class ReturnState extends Equatable {
  const ReturnState();

  @override
  List<Object?> get props => [];
}

enum StoppedReturn { timedOut, cancelled }

class Riding extends ReturnState {
  const Riding({this.stopped});

  /// 반납을 시작했다가 돌아왔으면 그 까닭.
  final StoppedReturn? stopped;

  @override
  List<Object?> get props => [stopped];
}

class ReadingGuide extends ReturnState {
  const ReadingGuide();
}

class Shooting extends ReturnState {
  const Shooting(this.secondsLeft);
  final int secondsLeft;

  @override
  List<Object?> get props => [secondsLeft];
}

class Judging extends ReturnState {
  const Judging();
}

class NeedsMove extends ReturnState {
  const NeedsMove(this.issue, {required this.canSkip, this.others = const {}});
  final ParkingIssue issue;
  final Set<ParkingIssue> others;
  final bool canSkip;

  @override
  List<Object?> get props => [issue, others, canSkip];
}

class Sending extends ReturnState {
  const Sending({this.failures = 0});
  final int failures;

  @override
  List<Object?> get props => [failures];
}

class Returned extends ReturnState {
  const Returned(
    this.receipt, {
    this.review,
    this.waiting = false,
    this.mayNotify = false,
  });
  final Receipt receipt;

  /// 없으면 잘 세웠다는 답을 받은 것이다.
  final ReviewReason? review;

  /// 늦은 답이 아직 오는 중이다.
  final bool waiting;

  /// 늦은 답이 아직 오는 중이고, 문제가 보이면 알린다.
  final bool mayNotify;

  bool get praised => review == null && !waiting;

  @override
  List<Object?> get props => [receipt, review, waiting, mayNotify];
}
