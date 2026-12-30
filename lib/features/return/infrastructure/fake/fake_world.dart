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

enum Network { normal, offline, replyLost }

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
  final _receipts = <String, Receipt>{};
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
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!_isOnline || isOffline()) return const Failed(Failure.unreachable);
    final receipt = _receipts.putIfAbsent(draft.returnId, () {
      charges++;
      return _price(draft.pressedAt);
    });
    if (network == Network.replyLost) {
      network = Network.normal;
      return const Failed(Failure.disconnected);
    }
    return Ok(receipt);
  }

  /// 기기 시계는 틀릴 수 있어 대여 시작과 지금 사이로 맞춘다.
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
