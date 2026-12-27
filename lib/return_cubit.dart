import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'domain/parking_judge.dart';
import 'domain/return_draft.dart';
import 'domain/return_policy.dart';
import 'domain/return_server.dart';
import 'return_state.dart';

class ReturnCubit extends Cubit<ReturnState> {
  ReturnCubit({
    required this.judge,
    required this.server,
    required this.store,
    required this.policy,
    this.newId = randomId,
  }) : super(const Riding());

  static const shootingSeconds = 20;
  static const judgeTimeout = Duration(seconds: 4);

  /// 반납을 누른 뒤 요금을 멈춰 두는 최대 시간.
  static const holdLimit = Duration(minutes: 3);

  final ParkingJudge judge;
  final ReturnServer server;
  final DraftStore store;
  final ReturnPolicy Function() policy;
  final String Function() newId;

  Timer? _timer;
  ReturnDraft? _draft;
  ParkingPhoto? _photo;
  bool _guideSeen = false;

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
    final held = clock.now().difference(_draft!.pressedAt);
    _timer = Timer(holdLimit - held, () => unawaited(_backToRiding()));
  }

  void _startShooting() {
    _timer?.cancel();
    emit(const Shooting(shootingSeconds));
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = (state as Shooting).secondsLeft - 1;
      left > 0 ? emit(Shooting(left)) : unawaited(_backToRiding());
    });
  }

  Future<void> _backToRiding() async {
    _timer?.cancel();
    _draft = null;
    emit(const Riding(timedOut: true));
    await store.clear();
  }

  /// 늦거나 실패한 판정은 「답 없음」이다. 이용자를 기다리게 하지 않는다.
  Future<Verdict?> _judgeInTime(ParkingPhoto photo) async {
    try {
      return await judge.judge(photo).timeout(judgeTimeout);
    } on Object {
      return null;
    }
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
      emit(Returned(receipt, review: draft.review));
      await store.clear();
    } on ConnectionLost {
      if (isClosed) return;
      emit(Sending(failures: failures + 1));
      final wait = Duration(seconds: min(30, 2 << min(failures, 4)));
      _timer = Timer(wait, () => unawaited(_send()));
    }
  }

  bool _holdExpired(ReturnDraft draft) =>
      clock.now().difference(draft.pressedAt) >= holdLimit;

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
