import 'dart:async';
import 'dart:math';

import 'package:bloc/bloc.dart';
import 'package:clock/clock.dart';
import 'package:return_assistant/core/result.dart';

import '../domain/entity/parking_photo.dart';
import '../domain/entity/return_draft.dart';
import '../domain/port/draft_store.dart';
import '../domain/port/return_server.dart';
import '../domain/value_object/decision.dart';
import 'check_parking.dart';
import 'return_state.dart';

class ReturnCubit extends Cubit<ReturnState> {
  ReturnCubit({
    required this.checkParking,
    required this.server,
    required this.store,
    this.newId = randomId,
  }) : super(const Riding());

  static const shootingSeconds = 20;

  final CheckParking checkParking;
  final ReturnServer server;
  final DraftStore store;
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
    final decision = await checkParking(
      photo.of(_draft!.returnId),
      retakes: _draft!.retakes,
    );
    if (isClosed) return;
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
    final result = await server.finish(draft);
    if (isClosed) return;
    switch (result) {
      case Ok(value: final receipt):
        _draft = null;
        final mayNotify = checkParking.mayNotify;
        emit(Returned(receipt, review: draft.review, mayNotify: mayNotify));
        if (mayNotify) checkParking.prepareNotice();
        await store.clear();
      case Failed():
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
