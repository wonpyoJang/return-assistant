import 'package:clock/clock.dart';

import '../domain/parking_judge.dart';
import '../domain/return_draft.dart';
import '../domain/return_server.dart';

enum Scene {
  good(Verdict(confidence: 0.97)),
  tactile(Verdict(issue: ParkingIssue.tactilePaving, confidence: 0.95)),
  missing(Verdict(issue: ParkingIssue.noVehicle, confidence: 1)),
  dark(Verdict(issue: ParkingIssue.crosswalk, confidence: 0.55));

  const Scene(this.verdict);
  final Verdict verdict;
}

enum Network { normal, offline, replyLost }

/// 실제 AI가 아니다. 장면마다 정해 둔 판정을 돌려준다.
class DemoJudge implements ParkingJudge {
  Scene scene = Scene.good;
  bool slow = false;

  @override
  Future<Verdict> judge(ParkingPhoto photo) async {
    final verdict = scene.verdict;
    await Future<void>.delayed(Duration(seconds: slow ? 10 : 1));
    return verdict;
  }
}

class DemoServer implements ReturnServer {
  DemoServer({required this.rideStartedAt});

  static const unlockFare = 1200;
  static const farePerMinute = 250;

  DateTime rideStartedAt;
  Network network = Network.normal;
  int charges = 0;
  int requests = 0;
  final _receipts = <String, Receipt>{};

  @override
  Future<Receipt> finish(ReturnDraft draft) async {
    requests++;
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (network == Network.offline) throw ConnectionLost();
    final receipt = _receipts.putIfAbsent(draft.returnId, () {
      charges++;
      return _price(draft.pressedAt);
    });
    if (network == Network.replyLost) {
      network = Network.normal;
      throw ConnectionLost();
    }
    return receipt;
  }

  /// 기기 시계는 틀릴 수 있어 대여 시작과 지금 사이로 맞춘다.
  Receipt _price(DateTime pressedAt) {
    final now = clock.now();
    var end = pressedAt.isAfter(now) ? now : pressedAt;
    if (end.isBefore(rideStartedAt)) end = rideStartedAt;
    final seconds = end.difference(rideStartedAt).inSeconds;
    final minutes = (seconds / 60).ceil().clamp(1, 24 * 60);
    return Receipt(
      minutes: minutes,
      fare: unlockFare + farePerMinute * minutes,
    );
  }

  void newRide(DateTime startedAt) {
    rideStartedAt = startedAt;
    charges = 0;
    requests = 0;
  }
}
