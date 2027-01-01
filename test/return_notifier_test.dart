import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/parking_log_link.dart';
import 'package:return_assistant/core/prefs_client.dart';
import 'package:return_assistant/features/parking_log/application/parking_log_parts.dart';
import 'package:return_assistant/features/parking_log/infrastructure/fake/memory_parking_log.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/return/application/state/return_notifier.dart';
import 'package:return_assistant/features/return/application/return_parts.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/entity/parking_photo.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/core/connection/connection.dart';
import 'package:return_assistant/features/return/domain/interface/port/late_notice.dart';
import 'package:return_assistant/features/return/domain/interface/port/parking_judge.dart';
import 'package:return_assistant/features/return/domain/interface/port/return_server.dart';
import 'package:return_assistant/features/return/domain/service/return_policy.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/device/device_draft_repository.dart';
import 'package:return_assistant/features/return/infrastructure/device/draft_client.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:riverpod/riverpod.dart';

import 'memory_prefs.dart';

class BrokenJudge extends FakeJudge {
  @override
  Future<JudgeResult> judge(ParkingPhoto photo) => throw StateError('모델 고장');
}

class NoPhotoJudge extends FakeJudge {
  @override
  Future<JudgeResult> judge(ParkingPhoto photo) async =>
      const Failed(Failure.noPhoto);
}

class RememberingJudge extends FakeJudge {
  final returnIds = <String?>[];

  @override
  Future<JudgeResult> judge(ParkingPhoto photo) async {
    returnIds.add(photo.returnId);
    return const Ok(Verdict(issues: {ParkingIssue.fallen}, confidence: 1));
  }
}

class SlowJudge extends FakeJudge {
  SlowJudge(this.seconds, {this.breaks = false});
  final int seconds;
  final bool breaks;

  @override
  Future<JudgeResult> judge(ParkingPhoto photo) async {
    final verdict = scene.verdict;
    await Future<void>.delayed(Duration(seconds: seconds));
    if (breaks) throw StateError('모델 고장');
    return Ok(verdict);
  }
}

/// 두 번 실패한 뒤에 받는다.
class RefusingServer extends FakeServer {
  RefusingServer(this.why);
  final Failure why;
  int times = 2;

  @override
  Future<ReturnResult> finish(ReturnDraft draft) async =>
      times-- > 0 ? Failed(why) : await super.finish(draft);
}

/// 첫 요청은 바로, 다음 요청은 3초 뒤에 실패하고 그 뒤로는 받는다.
class SlowRefusingServer extends FakeServer {
  int asked = 0;

  @override
  Future<ReturnResult> finish(ReturnDraft draft) async {
    asked++;
    if (asked > 2) return super.finish(draft);
    if (asked == 2) await Future<void>.delayed(const Duration(seconds: 3));
    return const Failed(Failure.disconnected);
  }
}

class SlowServer extends FakeServer {
  @override
  Future<ReturnResult> finish(ReturnDraft draft) async {
    await Future<void>.delayed(const Duration(seconds: 5));
    return super.finish(draft);
  }
}

class RememberingNotice implements LateNotice {
  final waiting = <String>[];
  final shown = <ParkingIssue>[];
  Set<ParkingIssue>? entrusted;
  int prepared = 0;

  @override
  void prepare() => prepared++;

  @override
  void waitFor(String photoId) => waiting.add(photoId);

  @override
  void entrust(String photoId, Set<ParkingIssue> issues) => entrusted = issues;

  @override
  void finish(String photoId, {ParkingIssue? issue}) {
    waiting.remove(photoId);
    if (issue != null) shown.add(issue);
  }
}

class ManualConnection implements Connection {
  final _controller = StreamController<bool>.broadcast();

  void comeBack() => _controller
    ..add(false)
    ..add(true);

  @override
  Stream<bool> get online => _controller.stream;
}

/// 간격을 흩지 않는다. 시험에서 시각을 정확히 세려고 쓴다.
class _Still implements Random {
  const _Still([this.value = 0]);
  final double value;

  @override
  double nextDouble() => value;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 늘 실패하며 언제 물었는지 적는다.
class DeadServer extends FakeServer {
  final asked = <DateTime>[];

  @override
  Future<ReturnResult> finish(ReturnDraft draft) async {
    asked.add(clock.now());
    return const Failed(Failure.unreachable);
  }
}

class World {
  World(
    this.time, {
    this.stage = RolloutStage.advise,
    FakeJudge? judge,
    FakeServer? server,
    this.random = const _Still(),
  }) : judge = judge ?? FakeJudge() {
    this.server = server ?? FakeServer();
    this.server.rideStartedAt = clock.now().subtract(
      const Duration(minutes: 13),
    );
    openApp();
  }

  final FakeAsync time;
  final Random random;
  final RolloutStage stage;
  final prefs = MemoryPrefs();
  late final drafts = DeviceDraftRepository(
    DraftClient(PrefsClient(prefs: prefs)),
  );
  final notice = RememberingNotice();
  final connection = ManualConnection();
  final FakeJudge judge;
  late final FakeServer server;
  late ProviderContainer app;
  final parkings = _Parkings();

  /// 기록으로 넘긴 예상 밖의 오류.
  final errors = <Object>[];

  /// 남은 기록의 점수. 새것부터.
  List<int?> get scores {
    final scores = <int?>[];
    parkings
        .load(20)
        .then((log) => scores.addAll(log!.records.map((r) => r.score)));
    time.flushMicrotasks();
    return scores;
  }

  int _ids = 0;

  void openApp() {
    app = ProviderContainer(
      overrides: [
        parkingJudgeProvider.overrideWithValue(judge),
        returnPolicyProvider.overrideWithValue(
          () => ReturnPolicy(stage: stage),
        ),
        deviceNoticeProvider.overrideWithValue(notice),
        returnServerProvider.overrideWithValue(server),
        unexpectedErrorProvider.overrideWithValue((error, _) {
          errors.add(error);
        }),
        connectionProvider.overrideWithValue(connection),
        draftRepositoryProvider.overrideWithValue(drafts),
        returnLogProvider.overrideWith(ParkingLogLink.new),
        parkingLogRepositoryProvider.overrideWithValue(parkings),
        returnProvider.overrideWith(
          () => ReturnNotifier(newId: () => 'return-${_ids++}', random: random),
        ),
      ],
    )..listen(returnProvider, (_, _) {});
    time.flushMicrotasks();
  }

  ReturnNotifier get notifier => app.read(returnProvider.notifier);
  ReturnState get state => app.read(returnProvider);

  /// 「새로 타기」. 앱은 켜 둔 채 반납만 처음부터 다시 만든다.
  void rideAgain() {
    app.invalidate(returnProvider);
    drafts.clear();
    time.flushMicrotasks();
    app.invalidate(returnProvider);
    expect(state, const Riding());
    time.flushMicrotasks();
  }

  void restartApp() {
    app.dispose();
    openApp();
  }

  void toCamera() {
    notifier.pressReturn();
    time.flushMicrotasks();
    notifier.closeGuide();
  }

  void shoot({String? path}) {
    notifier.takePhoto(ParkingPhoto('photo', path: path));
    time.flushMicrotasks();
  }

  void wait(int seconds) => time.elapse(Duration(seconds: seconds));
}

/// 남기라고 한 사진을 적어 둔다.
class _Parkings extends MemoryParkingLog {
  final kept = <(String, String)>[];

  @override
  Future<bool> keepPhoto(String returnId, String path) async {
    kept.add((returnId, path));
    return true;
  }
}

void scenario(
  String name,
  void Function(World w) body, {
  RolloutStage stage = RolloutStage.advise,
  FakeJudge? judge,
}) {
  test(
    name,
    () => fakeAsync((time) => body(World(time, stage: stage, judge: judge))),
  );
}

void main() {
  scenario('잘 세우면 한 번에 끝나고 13분 요금을 낸다', (w) {
    w.toCamera();
    w.shoot();
    w.wait(2);
    final done = w.state as Returned;
    expect(done.receipt.minutes, 13);
    expect(done.receipt.fare, 1750);
    expect(done.review, isNull);
    expect(w.prefs.text, isNull);
  });

  scenario('안내를 읽는 동안에는 촬영 시간이 줄지 않는다', (w) {
    w.notifier.pressReturn();
    w.wait(60);
    expect(w.state, const ReadingGuide());
    w.notifier.closeGuide();
    expect(w.state, const Shooting(20));
  });

  scenario('시간이 지나면 주행으로 돌아가고 안내는 다시 안 뜬다', (w) {
    w.toCamera();
    w.wait(20);
    expect(w.state, const Riding(stopped: StoppedReturn.timedOut));
    w.notifier.pressReturn();
    w.time.flushMicrotasks();
    expect(w.state, const Shooting(20));
  });

  for (final (name, open) in <(String, void Function(World))>[
    ('안내', (w) => w.notifier.pressReturn()),
    ('촬영', (w) => w.toCamera()),
  ]) {
    scenario('$name 화면에서 취소하면 바로 이어 타고 기록도 지운다', (w) {
      open(w);
      w.time.flushMicrotasks();
      w.notifier.cancel();
      w.wait(300);
      const cancelled = Riding(stopped: StoppedReturn.cancelled);
      expect(w.state, cancelled);
      expect(w.prefs.text, isNull);
      w.restartApp();
      expect(w.state, const Riding());
      expect(w.server.charges, 0);
    });
  }

  scenario('서버가 거절해도 저절로 다시 보내고, 받으면 끝난다', (w) {
    w.server.network = Network.refusing;
    w.toCamera();
    w.shoot();
    w.wait(60);
    expect((w.state as Unsent).needsHelp, isTrue);
    w.server.network = Network.normal;
    w.wait(31);
    expect(w.state, isA<Returned>());
    expect(w.server.charges, 1);
  });

  scenario('사진 없이 반납한 것을 앱을 다시 켜도 기억한다', judge: NoPhotoJudge(), (w) {
    w.server.network = Network.offline;
    w.toCamera();
    w.shoot();
    w.wait(1);
    expect((w.state as Unsent).draft.hasPhoto, isFalse);
    w.restartApp();
    expect((w.state as Unsent).draft.hasPhoto, isFalse);
    w.wait(2);
    expect((w.state as Unsent).draft.hasPhoto, isFalse);
    w.server.network = Network.normal;
    w.wait(5);
    expect((w.state as Returned).review, ReviewReason.noPhoto);
    expect(w.scores, [null]);
  });

  scenario('휴대폰에 저장하지 못해도 반납은 한 번에 끝난다', (w) {
    w.prefs.broken = true;
    w.restartApp();
    w.toCamera();
    w.shoot();
    w.wait(2);
    expect(w.state, isA<Returned>());
    expect(w.server.charges, 1);
  });

  scenario('찍은 뒤에 저장소가 고장 나도 보내는 중에 멈추지 않는다', (w) {
    w.toCamera();
    w.prefs.broken = true;
    w.shoot();
    w.wait(2);
    expect(w.state, isA<Returned>());
    expect(w.server.charges, 1);
  });

  scenario('깨진 기록이 남아 있어도 새로 반납할 수 있다', (w) {
    w.prefs.text = '{"returnId": "cut off';
    w.restartApp();
    w.time.flushMicrotasks();
    expect(w.state, const Riding());
    w.toCamera();
    w.shoot();
    w.wait(5);
    expect(w.state, isA<Returned>());
    expect(w.server.charges, 1);
  });

  scenario('반납과 취소를 되풀이해도 요금은 탄 시간만큼 낸다', (w) {
    for (var i = 0; i < 5; i++) {
      w.notifier.pressReturn();
      w.wait(10);
      w.notifier.cancel();
      w.wait(50);
    }
    w.toCamera();
    w.shoot();
    w.wait(2);
    expect((w.state as Returned).receipt.minutes, 18);
    expect(w.server.charges, 1);
  });

  scenario('사진을 보낸 뒤에는 취소할 수 없다', (w) {
    w.toCamera();
    w.shoot();
    w.notifier.cancel();
    expect(w.state, const Judging());
    w.wait(2);
    expect(w.state, isA<Returned>());
  });

  scenario('AI가 늦으면 4초 뒤 통과한다', (w) {
    w.judge.slow = true;
    w.toCamera();
    w.shoot();
    w.wait(5);
    expect((w.state as Returned).review, ReviewReason.noAnswer);
  });

  scenario('늦게라도 잘 세웠다는 답이 오면 완료 화면이 칭찬으로 바뀐다', (w) {
    w.judge.slow = true;
    w.toCamera();
    w.shoot();
    w.wait(5);
    expect((w.state as Returned).waiting, isTrue);
    w.wait(6);
    final praised = w.state as Returned;
    expect(praised.review, isNull);
    expect(praised.waiting, isFalse);
    expect(w.notice.shown, isEmpty);
    expect(w.server.charges, 1);
  });

  scenario('제때 온 답으로 점수를 매겨 한 번 남긴다', (w) {
    w.toCamera();
    w.shoot();
    w.wait(2);
    expect(w.scores, [100]);
    w.wait(60);
    expect(w.scores, [100]);
  });

  scenario('그대로 반납하면 어긴 만큼 뺀 점수를 남긴다', (w) {
    w.judge.scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    w.wait(2);
    expect(w.scores, isEmpty);
    w.notifier.skipMove();
    w.wait(2);
    expect(w.scores, [60]);
  });

  scenario('낸 사진은 보내지 못해도 남기고, 옮기기 전 사진은 남기지 않는다', (w) {
    w.server.network = Network.offline;
    w.judge.scene = Scene.tactile;
    w.toCamera();
    w.shoot(path: 'first');
    w.wait(2);
    expect(w.parkings.kept, isEmpty);
    w.notifier.retake();
    w.time.flushMicrotasks();
    w.judge.scene = Scene.good;
    w.shoot(path: 'second');
    w.wait(2);
    expect(w.state, isA<Unsent>());
    expect(w.parkings.kept, [('return-0', 'second')]);
    w.restartApp();
    w.server.network = Network.normal;
    w.wait(60);
    expect(w.scores, [100]);
    expect(w.parkings.kept, hasLength(1));
  });

  scenario('사진을 찍지 못하면 남기지 않고 반납한다', (w) {
    w.toCamera();
    w.shoot();
    w.wait(2);
    expect(w.state, isA<Returned>());
    expect(w.parkings.kept, isEmpty);
  });

  scenario('옮기고 다시 찍으면 마지막 사진으로 매긴다', (w) {
    w.judge.scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    w.wait(2);
    w.notifier.retake();
    w.judge.scene = Scene.good;
    w.shoot();
    w.wait(2);
    expect(w.scores, [100]);
  });

  scenario('다시 찍은 사진에 답이 없으면 첫 사진의 점수를 쓰지 않는다', (w) {
    w.judge.scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    w.wait(2);
    w.notifier.retake();
    w.judge.slow = true;
    w.shoot();
    w.wait(5);
    expect(w.scores, [null]);
    w.wait(10);
    expect(w.scores, [60]);
  });

  for (final scene in [Scene.dark, Scene.missing]) {
    scenario('${scene.name}: 확인하지 못한 사진은 점수 없이 남긴다', (w) {
      w.judge.scene = scene;
      w.toCamera();
      w.shoot();
      w.wait(2);
      w.notifier.skipMove();
      w.wait(2);
      expect(w.scores, [null]);
    });
  }

  scenario('섀도 모드 단계에서는 점수를 매기지 않는다', (w) {
    w.judge.scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    w.wait(2);
    expect(w.scores, [null]);
  }, stage: RolloutStage.shadow);

  scenario('늦은 답이 오면 같은 기록에 점수를 적는다', (w) {
    w.judge.slow = true;
    w.toCamera();
    w.shoot();
    w.wait(5);
    expect(w.scores, [null]);
    w.wait(6);
    expect(w.scores, [100]);
  });

  scenario('새로 타기 시작한 뒤에 온 답도 앞 반납의 기록에 적는다', (w) {
    w.judge
      ..slow = true
      ..scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    w.wait(6);
    w.rideAgain();
    w.judge
      ..slow = false
      ..scene = Scene.good;
    w.toCamera();
    w.shoot();
    w.wait(2);
    expect(w.scores, [100, null]);
    w.wait(10);
    expect(w.scores, [100, 60]);
  });

  scenario('보내는 사이에 온 늦은 답은 반납이 끝날 때 함께 남긴다', (w) {
    w.judge.slow = true;
    w.server.network = Network.offline;
    w.toCamera();
    w.shoot();
    w.wait(20);
    expect(w.scores, isEmpty);
    w.server.network = Network.normal;
    w.wait(60);
    expect(w.scores, [100]);
  });

  scenario('보내다 앱이 꺼져도 다시 켜서 끝내면 점수가 남는다', (w) {
    w.judge.scene = Scene.tactile;
    w.server.network = Network.offline;
    w.toCamera();
    w.shoot();
    w.wait(2);
    w.notifier.skipMove();
    w.wait(2);
    w.restartApp();
    w.server.network = Network.normal;
    w.wait(60);
    expect(w.scores, [60]);
  });

  scenario('늦은 답이 문제거나 오지 않으면 칭찬하지 않는다', (w) {
    w.judge
      ..slow = true
      ..scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    w.wait(60);
    final asked = w.state as Returned;
    expect(asked.review, ReviewReason.noAnswer);
    expect(asked.waiting, isFalse);
  });

  scenario('30초가 지나면 그만 기다리고, 그 뒤의 답으로 칭찬하지 않는다', (w) {
    w.toCamera();
    w.shoot();
    w.wait(29);
    expect((w.state as Returned).waiting, isTrue);
    w.wait(2);
    expect((w.state as Returned).waiting, isFalse);
    w.wait(30);
    expect((w.state as Returned).review, ReviewReason.noAnswer);
  }, judge: SlowJudge(40));

  scenario('반납이 끝난 뒤 문제라는 답이 오면 한 번 알린다', (w) {
    w.judge
      ..slow = true
      ..scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    w.wait(9);
    expect(w.state, isA<Returned>());
    expect(w.notice.waiting, ['photo']);
    expect(w.notice.shown, isEmpty);
    w.wait(60);
    expect(w.notice.shown, [ParkingIssue.tactilePaving]);
    expect(w.notice.waiting, isEmpty);
    expect(w.state, isA<Returned>());
    expect(w.server.charges, 1);
  });

  scenario('늦은 답을 기다리는 반납이 끝났을 때만 알림 허락을 묻는다', (w) {
    w.toCamera();
    w.shoot();
    expect(w.notice.prepared, 0);
    w.wait(2);
    expect((w.state as Returned).mayNotify, isFalse);
    expect(w.notice.prepared, 0);

    w.restartApp();
    w.judge.slow = true;
    w.toCamera();
    w.shoot();
    w.wait(5);
    expect((w.state as Returned).mayNotify, isTrue);
    expect(w.notice.prepared, 1);
  });

  scenario('늦은 답을 알리지 않을 단계에서는 허락도 묻지 않는다', (w) {
    w.judge.slow = true;
    w.toCamera();
    w.shoot();
    w.wait(5);
    expect((w.state as Returned).mayNotify, isFalse);
    expect(w.notice.prepared, 0);
  }, stage: RolloutStage.shadow);

  scenario('새로 타기 시작해도 앞 반납의 늦은 답은 알린다', (w) {
    w.judge
      ..slow = true
      ..scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    w.wait(6);
    w.restartApp();
    w.wait(6);
    expect(w.notice.shown, [ParkingIssue.tactilePaving]);
  });

  scenario('판정을 기다리다 새로 타면 앞 반납의 답이 새 주행을 바꾸지 않는다', (w) {
    w.judge.scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    expect(w.state, const Judging());
    w.rideAgain();
    w.wait(10);
    expect(w.state, const Riding());
    expect(w.prefs.text, isNull);
  });

  scenario('보내다가 새로 타면 재시도를 멈춘다', (w) {
    w.server.network = Network.offline;
    w.toCamera();
    w.shoot();
    w.wait(5);
    expect(w.state, isA<Unsent>());
    w.rideAgain();
    final requests = w.server.requests;
    w.wait(60);
    expect(w.state, const Riding());
    expect(w.server.requests, requests);
  });

  test('보내다가 새로 타도 앞 반납이 새 반납의 기록을 지우지 않는다', () {
    fakeAsync((time) {
      final w = World(time, server: SlowServer())
        ..toCamera()
        ..shoot()
        ..wait(2);
      expect(w.state, const Sending());
      w
        ..rideAgain()
        ..toCamera()
        ..wait(10);
      expect(w.state, const Shooting(10));
      expect(w.prefs.text, isNotNull);
    });
  });

  scenario('새로 타면 앞 반납을 잊고 안내부터 다시 보인다', (w) {
    w.toCamera();
    w.rideAgain();
    w.wait(30);
    expect(w.state, const Riding(), reason: '앞 촬영의 시계가 멈춘다');
    w.notifier.pressReturn();
    w.time.flushMicrotasks();
    expect(w.state, const ReadingGuide());
  });

  scenario('제때 온 답은 화면에서만 말하고 알림을 보내지 않는다', (w) {
    w.judge.scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    w.wait(2);
    expect(w.state, isA<NeedsMove>());
    expect(w.notice.shown, isEmpty);
    expect(w.notice.waiting, isEmpty);
  });

  scenario('늦은 답이 기기가 없다는 것이어도 알린다', (w) {
    w.judge
      ..slow = true
      ..scene = Scene.missing;
    w.toCamera();
    w.shoot();
    w.wait(12);
    expect(w.notice.shown, [ParkingIssue.noVehicle]);
    expect(w.state, isA<Returned>());
  });

  for (final scene in [Scene.good, Scene.dark]) {
    scenario('늦은 답이 「${scene.name}」이면 알리지 않는다', (w) {
      w.judge
        ..slow = true
        ..scene = scene;
      w.toCamera();
      w.shoot();
      w.wait(12);
      expect(w.notice.shown, isEmpty);
      expect(w.notice.waiting, isEmpty);
    });
  }

  scenario('섀도 모드 단계에서는 늦은 답도 알리지 않는다', (w) {
    w.judge
      ..slow = true
      ..scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    w.wait(12);
    expect(w.notice.shown, isEmpty);
  }, stage: RolloutStage.shadow);

  scenario('이미 한 번 안내한 반납은 묻지도 또 알리지도 않는다', (w) {
    w.judge.scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    w.wait(2);
    w.judge.slow = true;
    w.notifier.retake();
    w.shoot();
    w.wait(12);
    expect(w.state, isA<Returned>());
    expect(w.notice.prepared, 0);
    expect(w.notice.shown, isEmpty);
  });

  for (final (name, judge, errors) in [
    ('30초가 넘은 답은', SlowJudge(31), isEmpty),
    ('늦게 고장 나면', SlowJudge(8, breaks: true), [isStateError]),
  ]) {
    test('$name 알리지 않는다', () {
      fakeAsync((time) {
        final w = World(time, judge: judge..scene = Scene.tactile);
        w.toCamera();
        w.shoot();
        w.wait(40);
        expect(w.state, isA<Returned>());
        expect(w.notice.shown, isEmpty);
        expect(w.notice.waiting, isEmpty);
        expect(w.errors, errors);
      });
    });
  }

  test('다시 찍은 사진도 같은 반납 번호로 묻는다', () {
    fakeAsync((time) {
      final judge = RememberingJudge();
      final w = World(time, judge: judge);
      w.toCamera();
      w.shoot();
      w.notifier.retake();
      time.flushMicrotasks();
      w.shoot();
      expect(judge.returnIds, ['return-0', 'return-0']);
      w.app.dispose();
    });
  });

  test('AI가 고장 나도 반납은 끝난다', () {
    fakeAsync((time) {
      final w = World(time, judge: BrokenJudge());
      w.toCamera();
      w.shoot();
      w.wait(1);
      expect((w.state as Returned).review, ReviewReason.noAnswer);
      expect(w.errors.single, isStateError);
    });
  });

  scenario('옮기고 다시 찍으면 통과한다', (w) {
    w.judge.scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    w.wait(1);
    expect(w.state, isA<NeedsMove>());
    w.judge.scene = Scene.good;
    w.notifier.retake();
    w.shoot();
    w.wait(2);
    expect((w.state as Returned).review, isNull);
  });

  scenario('기기가 안 보이면 한 번만 다시 찍게 하고 두 번째는 받는다', (w) {
    w.judge.scene = Scene.missing;
    w.toCamera();
    w.shoot();
    w.wait(1);
    expect((w.state as NeedsMove).issue, ParkingIssue.noVehicle);
    w.notifier.retake();
    w.shoot();
    w.wait(2);
    expect((w.state as Returned).review, ReviewReason.stillBlocked);
  }, stage: RolloutStage.enforce);

  scenario('AI가 계속 틀려도 두 번째에는 반납된다', (w) {
    w.judge.scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    w.wait(1);
    w.notifier.skipMove();
    expect(w.state, isA<NeedsMove>(), reason: '건너뛸 수 없는 단계');
    w.notifier.retake();
    w.shoot();
    w.wait(2);
    expect((w.state as Returned).review, ReviewReason.stillBlocked);
  }, stage: RolloutStage.enforce);

  scenario('통신이 돌아왔다는 신호가 오면 기다리지 않고 바로 보낸다', (w) {
    w.server.network = Network.offline;
    w.toCamera();
    w.shoot();
    w.wait(300);
    w.server.network = Network.normal;
    final requests = w.server.requests;
    w.connection.comeBack();
    w.wait(1);
    expect(w.state, isA<Returned>());
    expect(w.server.requests, requests + 1);
    expect(w.server.charges, 1);
  });

  for (final (random, seconds) in [
    (const _Still(), [2, 4, 8]),
    (const _Still(1), [1, 2, 4]),
  ]) {
    test('서버가 살아났을 때 몰리지 않게 $seconds초 사이로 흩어 보낸다', () {
      fakeAsync((time) {
        final server = DeadServer();
        final w = World(time, server: server, random: random);
        w.toCamera();
        w.shoot();
        w.wait(20);
        final gaps = [
          for (var i = 1; i < 4; i++)
            server.asked[i].difference(server.asked[i - 1]).inSeconds,
        ];
        expect(gaps, seconds);
        w.app.dispose();
      });
    });
  }

  test('신호가 1분 동안 끊겼다 붙었다 해도 반납을 잃지 않고 한 번만 결제한다', () {
    fakeAsync((time) {
      final server = RefusingServer(Failure.unreachable)..times = 40;
      final w = World(time, server: server);
      w.toCamera();
      w.shoot();
      for (var i = 0; i < 60; i++) {
        w.connection.comeBack();
        time.elapse(const Duration(seconds: 1));
      }
      expect(w.state, isA<Returned>());
      expect(server.times, lessThan(0));
      expect(w.prefs.text, isNull);
    });
  });

  scenario('신호가 여러 번 와도 겹쳐 보내지 않는다', (w) {
    w.server.network = Network.offline;
    w.toCamera();
    w.shoot();
    w.wait(300);
    final requests = w.server.requests;
    w.connection
      ..comeBack()
      ..comeBack();
    w.time.flushMicrotasks();
    w.connection.comeBack();
    w.time.flushMicrotasks();
    expect(w.server.requests, requests + 1);
  });

  scenario('신호가 없어도 저절로 끝나고 요금은 늘지 않는다', (w) {
    w.server.network = Network.offline;
    w.toCamera();
    w.shoot();
    w.wait(300);
    expect((w.state as Unsent).failures, greaterThan(3));
    w.server.network = Network.normal;
    w.wait(40);
    expect((w.state as Returned).receipt.fare, 1750);
  });

  for (final why in Failure.values) {
    test('${why.name}: 까닭이 무엇이든 재시도해 반납을 끝낸다', () {
      fakeAsync((time) {
        final w = World(time, server: RefusingServer(why))
          ..toCamera()
          ..shoot()
          ..wait(1);
        expect((w.state as Unsent).failures, greaterThan(0));
        w.wait(10);
        expect(w.state, isA<Returned>());
        expect(w.server.charges, 1);
      });
    });
  }

  group('다시 보내기를 누르면', () {
    void stuck(void Function(World w) body) => fakeAsync((time) {
      final w = World(time, server: DeadServer())
        ..toCamera()
        ..shoot()
        ..wait(1);
      body(w);
      w.app.dispose();
    });
    Resend resend(World w) => (w.state as Unsent).resend;

    test('바로 실패해도 1초 동안 보내는 중이라고 보이고 결과를 알린다', () {
      stuck((w) {
        expect(resend(w), Resend.none);
        w.notifier.sendNow();
        w.time.elapse(const Duration(milliseconds: 900));
        expect(resend(w), Resend.going);
        w.time.elapse(const Duration(milliseconds: 200));
        expect(resend(w), Resend.failed);
      });
    });

    test('그 뒤 저절로 보내는 동안 화면이 바뀌지 않는다', () {
      stuck((w) {
        w.notifier.sendNow();
        w.wait(2);
        for (var i = 0; i < 60; i++) {
          w.wait(1);
          expect(resend(w), Resend.failed);
        }
      });
    });
  });

  test('누르지 않았으면 보내는 중이라고 바꾸지 않는다', () {
    fakeAsync((time) {
      final w = World(time, server: SlowRefusingServer())
        ..toCamera()
        ..shoot()
        ..wait(3);
      expect((w.state as Unsent).resend, Resend.none);
      w.notifier.sendNow();
      expect((w.state as Unsent).resend, Resend.going);
      w.wait(30);
      expect(w.state, isA<Returned>());
    });
  });

  scenario('다시 켠 앱에서 또 실패하면 까닭을 알린다', (w) {
    w.server.network = Network.offline;
    w.toCamera();
    w.shoot();
    w.wait(3);
    w.restartApp();
    expect((w.state as Unsent).failure, isNull);
    w.wait(2);
    expect((w.state as Unsent).failure, Failure.unreachable);
    expect((w.state as Unsent).resend, Resend.none);
  });

  test('답을 기다리는 중에 또 눌러도 겹쳐 보내지 않는다', () {
    fakeAsync((time) {
      final server = SlowRefusingServer();
      final w = World(time, server: server)
        ..toCamera()
        ..shoot()
        ..wait(3);
      expect(server.asked, 2);
      w.notifier.sendNow();
      time.flushMicrotasks();
      expect(server.asked, 2);
      w.wait(30);
      expect(w.state, isA<Returned>());
      expect(server.asked, 3);
    });
  });

  scenario('서버의 답만 사라져도 결제는 한 번이다', (w) {
    w.server.network = Network.replyLost;
    w.toCamera();
    w.shoot();
    w.wait(10);
    expect(w.state, isA<Returned>());
    expect(w.server.requests, 2);
    expect(w.server.charges, 1);
  });

  scenario('보내다가 앱이 꺼져도 다시 켜면 이어서 끝난다', (w) {
    w.server.network = Network.replyLost;
    w.toCamera();
    w.shoot();
    w.wait(2);
    w.restartApp();
    w.wait(2);
    expect((w.state as Returned).receipt.fare, 1750);
    expect(w.server.charges, 1);
  });

  scenario('찍기 전에 앱이 꺼지면 촬영부터 이어 간다', (w) {
    w.toCamera();
    w.wait(5);
    w.restartApp();
    expect(w.state, const Shooting(20));
  });

  scenario('요금을 멈춰 둔 시간이 지나면 주행으로 돌아간다', (w) {
    w.toCamera();
    w.app.dispose();
    w.wait(181);
    w.openApp();
    expect(w.state, const Riding(stopped: StoppedReturn.timedOut));
    expect(w.prefs.text, isNull);
  });

  scenario('안내를 3분 넘게 띄워 두면 요금이 다시 흐른다', (w) {
    w.notifier.pressReturn();
    w.wait(181);
    expect(w.state, const Riding(stopped: StoppedReturn.timedOut));
    expect(w.prefs.text, isNull);
    w.notifier.pressReturn();
    w.time.flushMicrotasks();
    expect(w.state, const Shooting(20));
    w.shoot();
    w.wait(2);
    expect((w.state as Returned).receipt.minutes, 17);
  });

  scenario('옮기라는 안내를 3분 넘게 띄워 두면 요금이 다시 흐른다', (w) {
    w.judge.scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    w.wait(181);
    expect(w.state, const Riding(stopped: StoppedReturn.timedOut));
    expect(w.server.requests, 0);
  });

  scenario('앱이 멈춰 있다가 3분 뒤 눌러도 그대로 반납되지 않는다', (w) {
    w.judge.scene = Scene.tactile;
    w.toCamera();
    w.shoot();
    w.wait(2);
    expect(w.state, isA<NeedsMove>());
    final later = clock.now().add(const Duration(minutes: 4));
    withClock(Clock.fixed(later), w.notifier.skipMove);
    w.time.flushMicrotasks();
    expect(w.state, const Riding(stopped: StoppedReturn.timedOut));
    expect(w.server.requests, 0);
  });

  scenario('3분이 되기 전에 시작한 촬영은 20초를 다 쓴다', (w) {
    w.notifier.pressReturn();
    w.wait(175);
    w.notifier.closeGuide();
    w.wait(15);
    expect(w.state, const Shooting(5));
    w.shoot();
    w.wait(2);
    expect((w.state as Returned).receipt.minutes, 13);
  });

  scenario('반납과 촬영을 연달아 눌러도 한 번만 처리한다', (w) {
    w.notifier.pressReturn();
    w.notifier.pressReturn();
    w.time.flushMicrotasks();
    w.notifier.closeGuide();
    w.shoot();
    w.shoot();
    w.wait(3);
    expect(w.server.requests, 1);
  });
}
