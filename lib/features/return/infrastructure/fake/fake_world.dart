import 'dart:async';

import 'package:clock/clock.dart';
import 'package:return_assistant/core/connection/connection.dart';
import 'package:return_assistant/core/result.dart';

import '../../domain/entity/parking_photo.dart';
import '../../domain/entity/return_draft.dart';
import '../../domain/interface/port/parking_judge.dart';
import '../../domain/interface/port/return_server.dart';
import '../../domain/value_object/fare_rule.dart';
import '../../domain/value_object/receipt.dart';
import '../../domain/value_object/verdict.dart';

enum Scene {
  good(Verdict(confidence: 0.97)),
  tactile(Verdict(issues: {ParkingIssue.tactilePaving}, confidence: 0.95)),
  missing(Verdict(issues: {ParkingIssue.noVehicle}, confidence: 1)),
  dark(Verdict(issues: {ParkingIssue.crosswalk}, confidence: 0.55));

  const Scene(this.verdict);
  final Verdict verdict;
}

enum Network { normal, offline, replyLost, refusing }

/// 실제 AI가 아니다. 장면마다 정해 둔 판정을 돌려준다.
class FakeJudge implements ParkingJudge {
  Scene scene = Scene.good;
  bool slow = false;

  @override
  Future<JudgeResult> judge(ParkingPhoto photo) async {
    final verdict = scene.verdict;
    await Future<void>.delayed(Duration(seconds: slow ? 10 : 1));
    return Ok(verdict);
  }
}

/// 같은 번호의 반납이 처음과 같은지 가리는 값. 앱이 꺼졌다 켜지면 누른 때는
/// 밀리초까지만 남고, 업데이트하면 확인할 까닭이 바뀔 수 있어 견주지 않는다.
typedef _Content = (int pressedAtMs, String? photoId);

class FakeServer implements ReturnServer, Connection {
  FakeServer({DateTime? rideStartedAt, this.isOffline = _online})
    : rideStartedAt = rideStartedAt ?? _rideStart();

  static const fareRule = FareRule(
    unlock: 1200,
    perMinute: 250,
    flatStart: FlatStart(minutes: 10, fare: 1000),
  );

  DateTime rideStartedAt;
  int charges = 0;
  int requests = 0;

  /// 결제가 끝나기 전에는 영수증이 없다.
  final _received = <String, (_Content, Receipt?)>{};
  final _changes = StreamController<bool>.broadcast();
  Network _network = Network.normal;

  /// 진짜 휴대폰에서 쓸 때 그 휴대폰의 통신을 따른다.
  final bool Function() isOffline;

  Network get network => _network;
  set network(Network next) {
    _network = next;
    _changes.add(_isOnline);
  }

  bool get _isOnline => _network != Network.offline;

  @override
  Stream<bool> get online => Stream.multi((hearing) {
    hearing.add(_isOnline);
    final changes = _changes.stream.listen(hearing.add);
    hearing.onCancel = changes.cancel;
  });

  @override
  Future<ReturnResult> finish(ReturnDraft draft) async {
    requests++;
    await _wait();
    if (!_isOnline || isOffline()) return const Failed(Failure.unreachable);
    if (network == Network.refusing) return const Failed(Failure.conflict);
    final result = await _payOnce(draft);
    if (network == Network.replyLost) {
      network = Network.normal;
      return const Failed(Failure.disconnected);
    }
    return result;
  }

  Future<ReturnResult> _payOnce(ReturnDraft draft) async {
    final content = (draft.pressedAt.millisecondsSinceEpoch, draft.photoId);
    if (_received[draft.returnId] case (final first, final receipt)?) {
      if (first != content) return const Failed(Failure.conflict);
      if (receipt == null) return const Failed(Failure.inProgress);
      return Ok(receipt);
    }
    // 결제하는 사이 같은 번호가 또 와도 알아보게 먼저 적는다.
    _received[draft.returnId] = (content, null);
    await _wait();
    charges++;
    final receipt = _price(draft.pressedAt);
    _received[draft.returnId] = (content, receipt);
    return Ok(receipt);
  }

  static Future<void> _wait() =>
      Future<void>.delayed(const Duration(milliseconds: 300));

  /// 휴대폰 시계는 틀릴 수 있어 대여 시작과 지금 사이로 맞춘다.
  Receipt _price(DateTime pressedAt) {
    final now = clock.now();
    final end = pressedAt.isAfter(now) ? now : pressedAt;
    return fareRule.price(end.difference(rideStartedAt));
  }

  static bool _online() => false;

  static DateTime _rideStart() =>
      clock.now().subtract(const Duration(minutes: 12, seconds: 30));

  /// [startedAt]이 없으면 타고 있던 것처럼 시작한다.
  void newRide({DateTime? startedAt}) {
    rideStartedAt = startedAt ?? _rideStart();
    charges = 0;
    requests = 0;
  }
}
