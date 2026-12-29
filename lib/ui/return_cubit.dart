import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/late_notice.dart';
import '../domain/parking_judge.dart';
import '../domain/return_draft.dart';
import '../domain/return_policy.dart';
import '../domain/return_server.dart';
import 'return_state.dart';

class ReturnCubit extends Cubit<ReturnState> {
  ReturnCubit({
    required this.judge,
    required this.server,
    required this.store,
    required this.policy,
    this.notice = const NoNotice(),
    this.newId = randomId,
  }) : super(const Riding());

  static const shootingSeconds = 20;
  static const judgeTimeout = Duration(seconds: 4);

  /// 이보다 늦은 답은 이용자가 이미 떠났을 때라 알리지 않는다.
  static const lateLimit = Duration(seconds: 30);

  final ParkingJudge judge;
  final ReturnServer server;
  final DraftStore store;
  final ReturnPolicy Function() policy;
  final LateNotice notice;
  final String Function() newId;

  Timer? _timer;
  ReturnDraft? _draft;
  ParkingPhoto? _photo;
  bool _guideSeen = false;
  bool _mayNotify = false;

  /// 앱을 켤 때 끝내지 못한 반납이 있으면 이어 간다.
  Future<void> resume() async {
    final draft = await store.load();
    if (draft == null || _draft != null || isClosed) return;
    if (draft.step == DraftStep.sending) {
      _draft = draft;
      return _send();
    }
    _guideSeen = true;
    if (_holdExpired(draft)) return _backToRiding();
    _draft = draft;
    _startShooting();
  }

  Future<void> pressReturn() async {
    if (state is! Riding || _draft != null) return;
    final draft = ReturnDraft(returnId: newId(), pressedAt: clock.now());
    _draft = draft;
    await store.save(draft);
    if (isClosed) return;
    if (_guideSeen) return _startShooting();
    _guideSeen = true;
    _waitForUser(const ReadingGuide());
  }

  Future<void> closeGuide() async {
    if (state is! ReadingGuide) return;
    if (_holdExpired(_draft!)) return _backToRiding();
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
    _timer?.cancel();
    _photo = photo;
    emit(const Judging());
    final verdict = await _judgeInTime(photo.of(_draft!.returnId));
    if (isClosed) return;
    final decision = policy().decide(verdict, retakes: _draft!.retakes);
    switch (decision) {
      case Accept(:final review):
        await _accept(review);
      case AskToMove(:final issue, :final canSkip):
        _waitForUser(NeedsMove(issue, canSkip: canSkip));
    }
  }

  Future<void> retake() async {
    if (state is! NeedsMove) return;
    if (_holdExpired(_draft!)) return _backToRiding();
    _startShooting();
    _draft = _draft!.retaking();
    await store.save(_draft!);
  }

  Future<void> skipMove() async {
    if (state case NeedsMove(canSkip: true)) {
      if (_holdExpired(_draft!)) return _backToRiding();
      await _accept(ReviewReason.skipped);
    }
  }

  Future<void> sendNow() async {
    if (state case Sending(:final failures) when failures > 0) {
      _timer?.cancel();
      await _send();
    }
  }

  /// 이용자가 화면을 띄워 둔 채 요금을 계속 멈춰 두지 못하게 한다.
  void _waitForUser(ReturnState waiting) {
    _timer?.cancel();
    emit(waiting);
    final left = _draft!.holdLeft(clock.now());
    _timer = Timer(left, () => unawaited(_backToRiding()));
  }

  void _startShooting() {
    _timer?.cancel();
    emit(const Shooting(shootingSeconds));
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = (state as Shooting).secondsLeft - 1;
      left > 0 ? emit(Shooting(left)) : unawaited(_backToRiding());
    });
  }

  Future<void> _backToRiding([
    StoppedReturn why = StoppedReturn.timedOut,
  ]) async {
    _timer?.cancel();
    _draft = null;
    emit(Riding(stopped: why));
    await store.clear();
  }

  /// 늦거나 실패한 판정은 「답 없음」이다. 이용자를 기다리게 하지 않는다.
  Future<Verdict?> _judgeInTime(ParkingPhoto photo) async {
    notice.waitFor(photo.id);
    final askedAt = clock.now();
    final retakes = _draft!.retakes;
    final answer = Future.sync(() => judge.judge(photo));
    try {
      final verdict = await answer.timeout(judgeTimeout);
      notice.finish(photo.id);
      return verdict;
    } on TimeoutException {
      _mayNotify = policy().mayAsk(retakes: retakes);
      unawaited(_noticeLate(photo.id, answer, askedAt, retakes));
      return null;
    } on Object {
      notice.finish(photo.id);
      return null;
    }
  }

  /// 제때 왔다면 옮겨 달라고 했을 답만 알린다. 새로 타기 시작해 이 화면이
  /// 닫혔어도 앞 반납의 일이므로 알린다.
  Future<void> _noticeLate(
    String photoId,
    Future<Verdict> answer,
    DateTime askedAt,
    int retakes,
  ) async {
    ParkingIssue? late;
    try {
      final decision = policy().decide(await answer, retakes: retakes);
      final inTime = clock.now().difference(askedAt) <= lateLimit;
      if (decision case AskToMove(
        :final issue,
      ) when inTime && issue.needsMove) {
        late = issue;
      }
    } on Object {
      // 끝내 답이 없으면 운영팀 확인 목록에만 남는다.
    }
    _mayNotify = false;
    notice.finish(photoId, issue: late);
  }

  Future<void> _accept(ReviewReason? review) async {
    _timer?.cancel();
    _draft = _draft!.sending(photoId: _photo!.id, review: review);
    emit(const Sending());
    await store.save(_draft!);
    await _send();
  }

  Future<void> _send() async {
    if (isClosed) return;
    final failures = state is Sending ? (state as Sending).failures : 0;
    emit(Sending(failures: failures));
    final draft = _draft!;
    try {
      final receipt = await server.finish(draft);
      if (isClosed) return;
      _draft = null;
      emit(Returned(receipt, review: draft.review, mayNotify: _mayNotify));
      if (_mayNotify) notice.prepare();
      await store.clear();
    } on ConnectionLost {
      if (isClosed) return;
      emit(Sending(failures: failures + 1));
      final wait = Duration(seconds: min(30, 2 << min(failures, 4)));
      _timer = Timer(wait, () => unawaited(_send()));
    }
  }

  bool _holdExpired(ReturnDraft draft) =>
      draft.holdLeft(clock.now()) <= Duration.zero;

  static String randomId() {
    final random = Random.secure();
    return List.generate(16, (_) {
      return random.nextInt(256).toRadixString(16).padLeft(2, '0');
    }).join();
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
