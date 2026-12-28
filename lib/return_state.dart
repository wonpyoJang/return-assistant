import 'package:equatable/equatable.dart';

import 'domain/parking_judge.dart';
import 'domain/return_policy.dart';
import 'domain/return_server.dart';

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
  const NeedsMove(this.issue, {required this.canSkip});
  final ParkingIssue issue;
  final bool canSkip;

  @override
  List<Object?> get props => [issue, canSkip];
}

class Sending extends ReturnState {
  const Sending({this.failures = 0});
  final int failures;

  @override
  List<Object?> get props => [failures];
}

class Returned extends ReturnState {
  const Returned(this.receipt, {this.review});
  final Receipt receipt;
  final ReviewReason? review;

  @override
  List<Object?> get props => [receipt, review];
}
