import 'package:equatable/equatable.dart';
import 'package:return_assistant/core/result.dart';

import '../../domain/entity/return_draft.dart';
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
  const Sending();
}

/// 이용자가 시킨 재전송. 저절로 하는 재전송은 화면에 드러내지 않는다.
enum Resend { none, going, failed }

/// 서버가 아직 반납을 받았다고 답하지 않았다. 끝날 때까지 저절로 다시 보낸다.
class Unsent extends ReturnState {
  const Unsent(
    this.draft, {
    this.failure,
    this.failures = 0,
    this.resend = Resend.none,
    this.needsHelp = false,
  });

  /// 보내려는 반납. 요금은 누른 시각까지만 계산한다.
  final ReturnDraft draft;

  /// 마지막으로 실패한 까닭. 앱을 다시 켜 처음 보내는 중이면 아직 없다.
  final Failure? failure;
  final int failures;
  final Resend resend;

  /// 기다려도 풀리지 않을 수 있어 고객센터를 함께 알린다. 한번 알리면 끝날
  /// 때까지 거두지 않는다.
  final bool needsHelp;

  Unsent resending() => Unsent(
    draft,
    failure: failure,
    failures: failures,
    resend: Resend.going,
    needsHelp: needsHelp,
  );

  Unsent failed(Failure why) => Unsent(
    draft,
    failure: why,
    failures: failures + 1,
    resend: failure == null || resend == Resend.none
        ? Resend.none
        : Resend.failed,
    needsHelp:
        needsHelp ||
        why.isLasting ||
        (failure != null && resend == Resend.going),
  );

  @override
  List<Object?> get props => [draft, failure, failures, resend, needsHelp];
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
