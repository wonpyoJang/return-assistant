import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:return_assistant/core/connection/connection.dart';
import 'package:return_assistant/core/random_id.dart';
import 'package:return_assistant/core/result.dart';
import 'package:riverpod/riverpod.dart';

import '../../domain/entity/parking_photo.dart';
import '../../domain/entity/return_draft.dart';
import '../../domain/interface/repository/draft_repository.dart';
import '../../domain/value_object/decision.dart';
import 'late_notice_notifier.dart';
import '../return_parts.dart';
import 'return_state.dart';
import '../use_case/check_parking.dart';
import '../use_case/log_return.dart';
import '../use_case/resume_return.dart';
import '../use_case/submit_return.dart';

/// 다른 화면에 가려져도 제한 시간과 재시도는 계속 돈다.
/// 새로 타면 `invalidate`로 처음부터 다시 만든다.
final returnProvider = NotifierProvider<ReturnNotifier, ReturnState>(
  ReturnNotifier.new,
);

/// `invalidate`는 이 객체를 다시 쓴다. 앞 주행의 것이 섞이지 않게 [build]에서
/// 필드를 비우고, 기다리는 메서드는 시작할 때의 `ref`로 끝났는지 묻는다.
class ReturnNotifier extends Notifier<ReturnState> {
  ReturnNotifier({this.newId = randomId, Random? random})
    : _random = random ?? Random();

  static const shootingSeconds = 20;

  /// 바로 실패해도 눌린 것을 알아볼 수 있게 「보내고 있어요」를 보이는 시간.
  static const resendShown = Duration(seconds: 1);

  final String Function() newId;
  final Random _random;

  late CheckParking _checkParking;
  late SubmitReturn _submit;
  late LogReturn _logReturn;
  late DraftRepository _drafts;

  Timer? _timer;
  DateTime? _resentAt;
  ReturnDraft? _draft;
  ParkingPhoto? _photo;
  bool _guideSeen = false;
  bool _praisedLate = false;

  @override
  ReturnState build() {
    final ref = this.ref;
    final logReturn = LogReturn(ref.watch(returnLogProvider));
    _logReturn = logReturn;
    late final CheckParking checkParking;
    checkParking = CheckParking(
      judge: ref.watch(parkingJudgeProvider),
      policy: ref.watch(returnPolicyProvider),
      notice: ref.watch(lateNoticeProvider.notifier),
      onUnexpected: ref.watch(unexpectedErrorProvider),
      onLate: (decision) {
        logReturn.hearLate(checkParking.confirmed);
        if (ref.mounted) _hearLate(decision);
      },
    );
    _checkParking = checkParking;
    _drafts = ref.watch(draftRepositoryProvider);
    final submit = SubmitReturn(
      server: ref.watch(returnServerProvider),
      drafts: _drafts,
    );
    _submit = submit;
    _draft = null;
    _photo = null;
    _resentAt = null;
    _guideSeen = false;
    _praisedLate = false;
    ref.onDispose(() {
      _timer?.cancel();
      submit.stop();
    });
    ref.onBackOnline(() => unawaited(_sendWaiting()));
    if (ref.watch(lastReturnProvider)() case final returned?) {
      // 지우기 전에 앱이 꺼졌으면 이미 끝난 반납을 또 보내게 된다.
      unawaited(_drafts.clear());
      return returned;
    }
    unawaited(_resume());
    return const Riding();
  }

  /// 앱을 켤 때 끝내지 못한 반납이 있으면 이어 간다.
  Future<void> _resume() async {
    final ref = this.ref;
    final unfinished = await ResumeReturn(_drafts)();
    if (!ref.mounted || unfinished == null || _draft != null) return;
    final (draft, next) = unfinished;
    _draft = draft;
    _guideSeen = next != NextStep.send;
    switch (next) {
      case NextStep.send:
        _resentAt = clock.now();
        state = Unsent(draft).resending();
        await _send();
      case NextStep.shoot:
        _startShooting();
      case NextStep.giveUp:
        await _backToRiding();
    }
  }

  Future<void> pressReturn() async {
    if (state is! Riding || _draft != null) return;
    final ref = this.ref;
    final draft = ReturnDraft(returnId: newId(), pressedAt: clock.now());
    _draft = draft;
    await _drafts.save(draft);
    if (!ref.mounted) return;
    if (_guideSeen) return _startShooting();
    _guideSeen = true;
    _waitForUser(const ReadingGuide());
  }

  Future<void> closeGuide() async {
    if (state is! ReadingGuide) return;
    if (_draft!.holdExpired(clock.now())) return _backToRiding();
    _startShooting();
  }

  /// 사진을 보내기 전까지만 되돌린다. 멈춰 둔 요금은 탄 시간대로 다시 센다.
  Future<void> cancel() async {
    if (state is ReadingGuide || state is Shooting) {
      await _backToRiding(StoppedReturn.cancelled);
    }
  }

  Future<void> takePhoto(ParkingPhoto photo) async {
    if (state is! Shooting) return;
    final ref = this.ref;
    _timer?.cancel();
    _photo = photo;
    state = const Judging();
    final decision = await _checkParking(
      photo.of(_draft!.returnId),
      retakes: _draft!.retakes,
    );
    if (!ref.mounted) return;
    switch (decision) {
      case Accept(:final review):
        await _accept(review);
      case AskToMove(:final issue, :final others, :final canSkip):
        _waitForUser(NeedsMove(issue, others: others, canSkip: canSkip));
    }
  }

  Future<void> retake() async {
    if (state is! NeedsMove) return;
    if (_draft!.holdExpired(clock.now())) return _backToRiding();
    _startShooting();
    _draft = _draft!.retaking();
    await _drafts.save(_draft!);
  }

  Future<void> skipMove() async {
    if (state case NeedsMove(canSkip: true)) {
      if (_draft!.holdExpired(clock.now())) return _backToRiding();
      await _accept(ReviewReason.skipped);
    }
  }

  /// 이용자가 다시 보내기를 눌렀다.
  Future<void> sendNow() async {
    final unsent = state;
    if (unsent is! Unsent || unsent.resend == Resend.going) return;
    _resentAt = clock.now();
    state = unsent.resending();
    await _sendWaiting();
  }

  /// 답을 기다리는 중이면 보내지 않는다. 겹치면 늦게 실패한 쪽이 끝난 반납을
  /// 재시도하려 한다.
  Future<void> _sendWaiting() async {
    final waiting = _timer?.isActive ?? false;
    if (state is! Unsent || !waiting) return;
    _timer?.cancel();
    await _send();
  }

  /// 이용자가 화면을 띄워 둔 채 요금을 계속 멈춰 두지 못하게 한다.
  void _waitForUser(ReturnState waiting) {
    _timer?.cancel();
    state = waiting;
    final left = _draft!.holdLeft(clock.now());
    _timer = Timer(left, () => unawaited(_backToRiding()));
  }

  void _startShooting() {
    _timer?.cancel();
    state = const Shooting(shootingSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = (state as Shooting).secondsLeft - 1;
      if (left > 0) {
        state = Shooting(left);
      } else {
        unawaited(_backToRiding());
      }
    });
  }

  Future<void> _backToRiding([
    StoppedReturn why = StoppedReturn.timedOut,
  ]) async {
    _timer?.cancel();
    _draft = null;
    state = Riding(stopped: why);
    await _drafts.clear();
  }

  Future<void> _accept(ReviewReason? review) async {
    _timer?.cancel();
    _draft = _draft!.sending(
      photoId: _photo!.id,
      review: review,
      issues: _checkParking.confirmed,
    );
    _logReturn.keepPhoto(_draft!, _photo!);
    await _send();
  }

  /// 늦게라도 잘 세웠다는 답이 오면 완료 화면이 칭찬으로 바뀐다. 이미 보낸
  /// 반납의 기록은 바꾸지 않는다.
  void _hearLate(Decision? decision) {
    _praisedLate = decision == const Accept();
    if (state case Returned(:final receipt, :final review)) {
      state = Returned(receipt, review: _praisedLate ? null : review);
    }
  }

  Future<void> _send() async {
    final ref = this.ref;
    final draft = _draft!;
    if (state is! Unsent) state = const Sending();
    final result = await _submit(draft);
    if (!ref.mounted || result == null) return;
    switch (result) {
      case Ok(value: final receipt):
        _draft = null;
        _logReturn(draft, receipt);
        final mayNotify = _checkParking.mayNotify;
        state = Returned(
          receipt,
          review: _praisedLate ? null : draft.review,
          waiting: _checkParking.waiting,
          mayNotify: mayNotify,
        );
        if (mayNotify) _checkParking.prepareNotice();
      case Failed(:final failure):
        await _keepResendShown();
        if (!ref.mounted) return;
        final before = switch (state) {
          final Unsent unsent => unsent,
          _ => Unsent(draft),
        };
        final failures = before.failures;
        state = before.failed(failure);
        final longest = Duration(seconds: min(30, 2 << min(failures, 4)));
        // 서버가 멈췄다 살아났을 때 모두가 같은 순간에 보내지 않게 흩는다.
        final wait = longest * (1 - _random.nextDouble() / 2);
        _timer = Timer(wait, () => unawaited(_send()));
    }
  }

  Future<void> _keepResendShown() async {
    final since = _resentAt;
    _resentAt = null;
    if (since == null) return;
    final left = resendShown - clock.now().difference(since);
    if (left > Duration.zero) await Future<void>.delayed(left);
  }
}
