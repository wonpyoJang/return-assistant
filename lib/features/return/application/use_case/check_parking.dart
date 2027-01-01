import 'dart:async';

import 'package:clock/clock.dart';
import 'package:return_assistant/core/result.dart';

import '../../domain/entity/parking_photo.dart';
import '../../domain/interface/port/late_notice.dart';
import '../../domain/interface/port/parking_judge.dart';
import '../../domain/service/return_policy.dart';
import '../../domain/value_object/decision.dart';
import '../../domain/value_object/verdict.dart';

/// 사진을 AI에게 보이고 이용자를 어떻게 대할지 정한다.
/// 제때 답이 없으면 통과시키고, 늦게 온 답은 알림으로 넘긴다.
class CheckParking {
  CheckParking({
    required this.judge,
    required this.policy,
    required this.notice,
    required this.onLate,
    required this.onUnexpected,
  });

  static const judgeTimeout = Duration(seconds: 4);

  /// 이보다 늦은 답은 이용자가 이미 떠났을 때라 알리지 않는다.
  static const lateLimit = Duration(seconds: 30);

  final ParkingJudge judge;
  final ReturnPolicy Function() policy;
  final LateNotice notice;

  /// 늦은 답을 더 기다리지 않을 때 한 번 불린다. 끝내 답이 없으면 null이다.
  final void Function(Decision? decision) onLate;

  /// 판정하는 코드가 약속과 달리 던졌을 때. 반납은 그래도 통과시킨다.
  final void Function(Object error, StackTrace stack) onUnexpected;

  bool _waiting = false;
  bool _mayNotify = false;
  Set<ParkingIssue>? _confirmed;

  /// 반납을 먼저 통과시키고 늦은 답을 기다리는 중이다.
  bool get waiting => _waiting;

  /// 늦은 답이 아직 오는 중이고, 문제가 보이면 알린다.
  bool get mayNotify => _mayNotify;

  /// 마지막 사진에서 확인된 문제. 답을 믿을 수 없거나 아직 없으면 null이다.
  Set<ParkingIssue>? get confirmed => _confirmed;

  void prepareNotice() => notice.prepare();

  Future<Decision> call(ParkingPhoto photo, {required int retakes}) async {
    final result = await _judgeInTime(photo, retakes);
    return _decide(result, retakes);
  }

  /// [result]가 null이면 제때 답이 없었던 것이다.
  Decision _decide(JudgeResult? result, int retakes) {
    final (verdict, hasPhoto) = switch (result) {
      Ok(:final value) => (value, true),
      Failed(:final failure) => (null, failure != Failure.noPhoto),
      null => (null, true),
    };
    final rules = policy();
    _confirmed = rules.confirmedIssues(verdict);
    return rules.decide(verdict, retakes: retakes, hasPhoto: hasPhoto);
  }

  /// 늦거나 실패한 판정은 「답 없음」이다. 이용자를 기다리게 하지 않는다.
  Future<JudgeResult?> _judgeInTime(ParkingPhoto photo, int retakes) async {
    notice.waitFor(photo.id);
    final askedAt = clock.now();
    final answer = Future.sync(() => judge.judge(photo));
    try {
      final result = await answer.timeout(judgeTimeout);
      notice.finish(photo.id);
      return result;
    } on TimeoutException {
      _waiting = true;
      _mayNotify = policy().mayAsk(retakes: retakes);
      notice.entrust(photo.id, _issuesToMove(retakes));
      unawaited(_noticeLate(photo.id, answer, askedAt, retakes));
      return null;
    } on Object catch (error, stack) {
      onUnexpected(error, stack);
      notice.finish(photo.id);
      return null;
    }
  }

  /// 확실한 답으로 왔을 때 옮겨 달라고 할 문제.
  Set<ParkingIssue> _issuesToMove(int retakes) => {
    for (final issue in ParkingIssue.values)
      if (policy().decide(
            Verdict(issues: {issue}, confidence: 1),
            retakes: retakes,
          )
          is AskToMove)
        issue,
  };

  /// 제때 왔다면 옮겨 달라고 했을 답만 알린다. 새로 타기 시작해 이 화면이
  /// 닫혔어도 앞 반납의 일이므로 알린다.
  Future<void> _noticeLate(
    String photoId,
    Future<JudgeResult> answer,
    DateTime askedAt,
    int retakes,
  ) async {
    Decision? late;
    try {
      final result = await answer.timeout(lateLimit - judgeTimeout);
      // 앱이 잠들면 타이머도 멈추므로 시계로 한 번 더 본다.
      if (clock.now().difference(askedAt) <= lateLimit) {
        late = _decide(result, retakes);
      }
    } on TimeoutException {
      // 끝내 답이 없으면 운영팀 확인 목록에만 남는다.
    } on Object catch (error, stack) {
      onUnexpected(error, stack);
    }
    _waiting = false;
    _mayNotify = false;
    notice.finish(
      photoId,
      issue: switch (late) {
        AskToMove(:final issue) => issue,
        _ => null,
      },
    );
    onLate(late);
  }
}
