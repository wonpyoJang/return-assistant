/// 정해 둔 순서로 화면을 저절로 돌리며 장면마다 걸린 시간을 잰다.
///
/// 기록은 메모리에만 두고 서버로는 아무것도 보내지 않는다. 재는 방법은
/// docs/performance.md에 있다.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:ffi';
import 'dart:io';
import 'dart:ui' show FramePhase, FrameTiming, PlatformDispatcher;

import 'package:flutter/material.dart' hide Size;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/app/assembly/phone_bike_check.dart';
import 'package:return_assistant/app/assembly/phone_fault_report.dart';
import 'package:return_assistant/app/bike_page.dart';
import 'package:return_assistant/app/fake_ride.dart';
import 'package:return_assistant/app/fault_report_page.dart';
import 'package:return_assistant/app/parking_pages.dart';
import 'package:return_assistant/app/phone_page.dart';
import 'package:return_assistant/app/place_search_page.dart';
import 'package:return_assistant/app/router.dart';
import 'package:return_assistant/app/splash.dart';
import 'package:return_assistant/core/connection/connection.dart';
import 'package:return_assistant/core/connection/phone_connection.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/parking_log/application/parking_log_parts.dart';
import 'package:return_assistant/features/parking_log/domain/entity/parking_record.dart';
import 'package:return_assistant/features/parking_log/domain/value_object/parking_rule.dart';
import 'package:return_assistant/features/parking_log/infrastructure/fake/memory_parking_log.dart';
import 'package:return_assistant/features/place_search/application/place_search_parts.dart';
import 'package:return_assistant/features/place_search/domain/interface/repository/recent_words_repository.dart';
import 'package:return_assistant/features/place_search/domain/value_object/recent_words.dart';
import 'package:return_assistant/features/place_search/infrastructure/fake/fake_place_server.dart';
import 'package:return_assistant/features/return/application/return_parts.dart';
import 'package:return_assistant/features/return/application/state/return_notifier.dart';
import 'package:return_assistant/features/return/domain/entity/parking_photo.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/domain/interface/port/answer_feedback.dart';
import 'package:return_assistant/features/return/domain/interface/port/return_log.dart';
import 'package:return_assistant/features/return/domain/interface/repository/draft_repository.dart';
import 'package:return_assistant/features/return/domain/value_object/receipt.dart';
import 'package:return_assistant/features/return/domain/value_object/server_answer.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/features/return/infrastructure/fake/no_notice.dart';
import 'package:return_assistant/main.dart' show ReturnAssistantApp;

final _frames = <FrameTiming>[];
final _scenes = <({String name, int from, int to})>[];
final _judge = FakeJudge();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isIOS) _keepAwake();
  WidgetsBinding.instance.addTimingsCallback(_frames.addAll);
  final splash = await SplashMotion.load();
  final app = ProviderContainer(
    overrides: [
      connectionProvider.overrideWithValue(const PhoneConnection()),
      parkingJudgeProvider.overrideWithValue(_judge),
      answerFeedbackProvider.overrideWithValue(const _NoFeedback()),
      returnServerProvider.overrideWith((ref) => ref.watch(fakeRideProvider)),
      draftRepositoryProvider.overrideWithValue(_NoDrafts()),
      returnLogProvider.overrideWithValue(const _NoLog()),
      deviceNoticeProvider.overrideWithValue(const NoNotice()),
      parkingLogRepositoryProvider.overrideWithValue(
        MemoryParkingLog(_records(300)),
      ),
      placeServerProvider.overrideWith(
        (_) => FakePlaceServer(isOffline: () => false),
      ),
      recentWordsRepositoryProvider.overrideWithValue(const _NoWords()),
      ...phoneFaultReport,
      ...phoneBikeCheck,
    ],
  );
  final router = appRouter(
    frame: (screen) => AppSplash(motion: splash, child: screen),
    ride: (_) => const PhonePage(),
    faultReport: (_) => const FaultReportPage(),
    places: (_) => const PlaceSearchPage(),
    parkings: (_) => const ParkingHistoryPage(),
    parking: ParkingRecordPage.new,
    scan: (_) => const ScanPage(),
    bike: BikePage.new,
  );
  runApp(
    UncontrolledProviderScope(
      container: app,
      child: ReturnAssistantApp(router: router),
    ),
  );
  BuildContext screen() => router.routerDelegate.navigatorKey.currentContext!;

  await _scene('켤 때', () => _wait(2500));
  await _scene('주행, 가만히', () => _wait(5000));
  await _scene('반납할 곳 찾기 열고 닫기', () async {
    for (var i = 0; i < 3; i++) {
      openPlaceSearch(screen());
      await _wait(700);
      router.pop();
      await _wait(700);
    }
  });
  openParkings(screen());
  await _scene('주차 기록 열기', () => _wait(900));
  await _scene('주차 기록 300개 훑기', () => _scroll(12000));
  goToRide(router);
  await _wait(700);
  await _scene('고장 신고 열고 닫기', () async {
    unawaited(openFaultReport(screen()));
    await _wait(900);
    router.pop(false);
    await _wait(700);
  });

  final ride = app.read(returnProvider.notifier);
  await _scene('카메라 열기', () async {
    await ride.pressReturn();
    await _wait(2500);
  });
  await _scene('카메라 켜 둔 채', () async {
    await ride.closeGuide();
    await _wait(4000);
  });
  _judge.scene = Scene.tactile;
  await _scene('판정과 경고 창', () async {
    unawaited(ride.takePhoto(const ParkingPhoto('one')));
    await _wait(2500);
  });
  await ride.retake();
  await _wait(1500);
  _judge.scene = Scene.good;
  await _scene('판정, 전송, 칭찬', () async {
    unawaited(ride.takePhoto(const ParkingPhoto('two')));
    await _wait(5000);
  });
  await _wait(1500);
  _report();
}

Future<void> _wait(int milliseconds) =>
    Future<void>.delayed(Duration(milliseconds: milliseconds));

Future<void> _scene(String name, Future<void> Function() run) async {
  final from = Timeline.now;
  await run();
  _scenes.add((name: name, from: from, to: Timeline.now));
}

Future<void> _scroll(double to) async {
  ScrollPosition? found;
  void look(Element element) {
    if (element is StatefulElement && element.state is ScrollableState) {
      final position = (element.state as ScrollableState).position;
      if (position.maxScrollExtent > 5000) found = position;
    }
    element.visitChildren(look);
  }

  WidgetsBinding.instance.rootElement!.visitChildren(look);
  final list = found ?? (throw StateError('긴 목록이 없다'));
  const time = Duration(milliseconds: 2500);
  await list.animateTo(to, duration: time, curve: Curves.easeInOut);
  await list.animateTo(0, duration: time, curve: Curves.easeInOut);
}

/// 60Hz 휴대폰의 한 장면은 16.7ms다. 만들기와 그리기를 따로 적는다.
void _report() {
  final view = PlatformDispatcher.instance.views.first;
  final lines = <Map<String, Object>>[];
  for (final (:name, :from, :to) in _scenes) {
    final frames = _frames.where((frame) {
      final at = frame.timestampInMicroseconds(FramePhase.buildStart);
      return at >= from && at < to;
    }).toList();
    if (frames.isEmpty) continue;
    lines.add({
      'scene': name,
      'frames': frames.length,
      'build': _spread(frames.map((frame) => frame.buildDuration)),
      'raster': _spread(frames.map((frame) => frame.rasterDuration)),
    });
  }
  final report = jsonEncode({
    'refreshRate': view.display.refreshRate,
    'width': view.physicalSize.width,
    'height': view.physicalSize.height,
    'scenes': lines,
  });
  File('${Directory.systemTemp.path}/perf.json').writeAsStringSync(report);
  debugPrint('PERF $report');
}

/// 밀리초로 [가운데, 90%, 99%, 가장 긴 것].
List<double> _spread(Iterable<Duration> times) {
  final sorted = [for (final time in times) time.inMicroseconds / 1000]..sort();
  double at(double part) => sorted[((sorted.length - 1) * part).round()];
  return [at(0.5), at(0.9), at(0.99), sorted.last];
}

Iterable<ParkingRecord> _records(int count) => [
  for (var i = 0; i < count; i++)
    ParkingRecord(
      returnId: '$i',
      parkedAt: DateTime.now().subtract(Duration(hours: 7 * i)),
      minutes: 5 + i % 40,
      fare: 1000 + 250 * (i % 40),
      broken: switch (i % 5) {
        0 => null,
        1 => const {ParkingRule.tactilePaving},
        _ => const {},
      },
    ),
];

class _NoFeedback implements AnswerFeedback {
  const _NoFeedback();
  @override
  Stream<ServerAnswer?> get answers => const Stream.empty();
  @override
  Future<Failure?> connect() async => null;
  @override
  Future<bool> saveOpinion(String photoId, {required bool right}) async => true;
}

class _NoDrafts implements DraftRepository {
  @override
  Future<ReturnDraft?> load() async => null;
  @override
  Future<void> save(ReturnDraft draft) async {}
  @override
  Future<void> clear() async {}
}

class _NoLog implements ReturnLog {
  const _NoLog();
  @override
  Future<List<int>?> photo(String returnId) async => null;

  @override
  void keepPhoto(String returnId, String path) {}
  @override
  void add(ReturnDraft draft, Receipt receipt) {}
  @override
  void correct(String returnId, Set<ParkingIssue> issues) {}
}

class _NoWords implements RecentWordsRepository {
  const _NoWords();
  @override
  Future<RecentWords> load() async => const RecentWords();
  @override
  Future<void> save(RecentWords words) async {}
}

typedef _Find = Pointer<Void> Function(Pointer<Uint8>);

/// 재는 도중에 화면이 꺼지면 장면이 나오지 않는다.
/// iOS에서는 Dart가 메인 스레드에서 돌아 UIKit을 바로 부를 수 있다.
void _keepAwake() {
  final process = DynamicLibrary.process();
  final malloc = process
      .lookupFunction<
        Pointer<Uint8> Function(Size),
        Pointer<Uint8> Function(int)
      >('malloc');
  Pointer<Uint8> text(String value) {
    final bytes = [...utf8.encode(value), 0];
    final at = malloc(bytes.length);
    at.asTypedList(bytes.length).setAll(0, bytes);
    return at;
  }

  final find = process.lookupFunction<_Find, _Find>('objc_getClass');
  final name = process.lookupFunction<_Find, _Find>('sel_registerName');
  final get = process
      .lookupFunction<
        Pointer<Void> Function(Pointer<Void>, Pointer<Void>),
        Pointer<Void> Function(Pointer<Void>, Pointer<Void>)
      >('objc_msgSend');
  final set = process
      .lookupFunction<
        Void Function(Pointer<Void>, Pointer<Void>, Bool),
        void Function(Pointer<Void>, Pointer<Void>, bool)
      >('objc_msgSend');
  final app = get(find(text('UIApplication')), name(text('sharedApplication')));
  set(app, name(text('setIdleTimerDisabled:')), true);
}
