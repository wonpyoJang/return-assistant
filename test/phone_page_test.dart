import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:return_assistant/app/parking_log_link.dart';
import 'package:return_assistant/features/parking_log/application/parking_log_parts.dart';
import 'package:return_assistant/features/parking_log/infrastructure/fake/memory_parking_log.dart';
import 'package:return_assistant/core/connection/connection.dart';
import 'package:return_assistant/app/fault_report_page.dart';
import 'package:return_assistant/app/bike_page.dart';
import 'package:return_assistant/app/fake_ride.dart';
import 'package:return_assistant/app/phone_page.dart';
import 'package:return_assistant/app/parking_pages.dart';
import 'package:return_assistant/app/ride_memory.dart';
import 'package:return_assistant/core/prefs_client.dart';
import 'package:return_assistant/app/place_search_page.dart';
import 'package:return_assistant/app/router.dart';
import 'package:return_assistant/app/splash.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/fault_report/application/fault_report_parts.dart';
import 'package:return_assistant/features/fault_report/infrastructure/fake/fake_fault_server.dart';
import 'package:return_assistant/features/place_search/application/state/chosen_place_notifier.dart';
import 'package:return_assistant/features/place_search/infrastructure/fake/fake_places.dart';
import 'package:return_assistant/features/return/application/state/return_notifier.dart';
import 'package:return_assistant/features/return/application/return_parts.dart';
import 'package:return_assistant/features/return/domain/entity/parking_photo.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/domain/interface/port/answer_feedback.dart';
import 'package:return_assistant/features/return/domain/interface/repository/draft_repository.dart';
import 'package:return_assistant/features/return/domain/interface/port/late_notice.dart';
import 'package:return_assistant/features/return/domain/interface/port/ride_display.dart';
import 'package:return_assistant/features/return/domain/value_object/ride_status.dart';
import 'package:return_assistant/features/return/domain/value_object/server_answer.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/features/return/ui/answer/notice_banner.dart';
import 'package:return_assistant/features/return/ui/return_view.dart';
import 'package:return_assistant/main.dart';

import 'korean_app.dart';
import 'memory_prefs.dart';

import 'screens.dart';

class _Drafts implements DraftRepository {
  ReturnDraft? saved;

  @override
  Future<ReturnDraft?> load() async => saved;

  @override
  Future<void> save(ReturnDraft draft) async => saved = draft;

  @override
  Future<void> clear() async => saved = null;
}

class _Feedback implements AnswerFeedback {
  final shown = StreamController<ServerAnswer?>.broadcast();
  final labels = <(String, bool)>[];
  Failure? problem;

  @override
  Stream<ServerAnswer?> get answers => shown.stream;

  @override
  Future<Failure?> connect() async => problem;

  @override
  Future<bool> saveOpinion(String photoId, {required bool right}) async {
    labels.add((photoId, right));
    return true;
  }
}

class _Notice implements LateNotice {
  final calls = <String>[];

  @override
  void waitFor(String photoId) => calls.add('waitFor $photoId');

  @override
  void prepare() => calls.add('prepare');

  @override
  void entrust(String photoId, Set<ParkingIssue> issues) =>
      calls.add('entrust $photoId ${issues.length}');

  @override
  void finish(String photoId, {ParkingIssue? issue}) =>
      calls.add('finish $photoId ${issue?.name}');
}

class _Display implements RideDisplay {
  _Display(this.shown);
  final List<RideStatus> shown;

  @override
  Future<void> prepare() async {}

  @override
  void show(RideStatus status) => shown.add(status);
}

void main() {
  final judge = FakeJudge()
    ..scene = Scene.tactile
    ..slow = true;
  late _Drafts drafts;
  late _Feedback feedback;
  late _Notice notice;
  late FakeServer ride;
  late MemoryPrefs prefs;
  late List<RideStatus> shown;

  setUp(() {
    drafts = _Drafts();
    feedback = _Feedback();
    notice = _Notice();
    ride = FakeServer();
    prefs = MemoryPrefs();
    shown = [];
  });

  Widget withParts(Widget child, {RideMemory? memory}) => ProviderScope(
    overrides: [
      if (memory != null) rideMemoryProvider.overrideWithValue(memory),
      parkingJudgeProvider.overrideWithValue(judge),
      answerFeedbackProvider.overrideWithValue(feedback),
      fakeRideProvider.overrideWithValue(ride),
      prefsClientProvider.overrideWithValue(PrefsClient(prefs: prefs)),
      returnServerProvider.overrideWithValue(ride),
      connectionProvider.overrideWithValue(ride),
      draftRepositoryProvider.overrideWithValue(drafts),
      returnLogProvider.overrideWith(ParkingLogLink.new),
      parkingLogRepositoryProvider.overrideWithValue(MemoryParkingLog()),
      deviceNoticeProvider.overrideWithValue(notice),
      rideDisplayProvider.overrideWithValue(_Display(shown)),
      faultServerProvider.overrideWithValue(FakeFaultServer()),
    ],
    child: child,
  );

  Future<void> open(WidgetTester tester, {SplashMotion? splash}) async {
    await tester.pumpWidget(
      koreanApp(withParts(AppSplash(motion: splash, child: const PhonePage()))),
    );
    await tester.pump();
  }

  /// 가려진 화면은 Riverpod이 구독을 멈춘다.
  Future<void> cover(WidgetTester tester) async {
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(MaterialPageRoute<void>(builder: (_) => const Scaffold())),
    );
    await settleScreen(tester);
    await settleScreen(tester);
    expect(find.byType(ReturnView), findsNothing);
  }

  Future<void> returnLate(WidgetTester tester, String photoId) async {
    final notifier = ProviderScope.containerOf(
      tester.element(find.byType(ReturnView)),
    ).read(returnProvider.notifier);
    await notifier.pressReturn();
    await notifier.closeGuide();
    unawaited(notifier.takePhoto(ParkingPhoto(photoId)));
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
  }

  testWidgets('반납 뒤에 온 답을 배너와 휴대폰 알림에 함께 넘긴다', (tester) async {
    await open(tester);
    final parts = ProviderScope.containerOf(
      tester.element(find.byType(ReturnView)),
    );
    parts.read(chosenPlaceProvider.notifier).choose(fakePlaces.first);
    await returnLate(tester, 'a');
    expect(find.textContaining('반납 완료'), findsOneWidget);
    expect(find.byType(NoticeBanner), findsNothing);
    final all = ParkingIssue.values.length;
    expect(notice.calls, ['waitFor a', 'entrust a $all', 'prepare']);

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.byType(NoticeBanner), findsOneWidget);
    expect(notice.calls.last, 'finish a tactilePaving');
    expect((ride.charges, drafts.saved), (1, null));

    final again = find.text('확인');
    await tester.tap(find.text('확인했어요'));
    await tester.pump();
    await tester.ensureVisible(again);
    await tester.tap(again);
    await tester.pump();
    expect(parts.read(chosenPlaceProvider), isNull);
    await returnLate(tester, 'b');
    expect(find.text('점자블록을 막고 있어요'), findsNothing, reason: '앞 반납의 문제다');
    expect(notice.calls, contains('waitFor b'));
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('보내던 반납이 있으면 스플래시가 가리지 않고 바로 이어진다', (tester) async {
    final splash = await tester.runAsync<SplashMotion?>(SplashMotion.load);
    expect(splash, isNotNull);
    drafts.saved = ReturnDraft(
      returnId: 'r',
      pressedAt: DateTime.now(),
      step: DraftStep.sending,
    );
    await open(tester, splash: splash);
    for (var i = 0; i < 3; i++) {
      await tester.pump();
    }
    expect(find.byType(Lottie), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await settleScreen(tester);
    expect(find.textContaining('반납 완료').hitTestable(), findsOneWidget);
    expect(ride.charges, 1);
  }, skip: kIsWeb);

  testWidgets('다른 화면에 가려져도 제한 시간이 지나면 요금이 다시 흐른다', (tester) async {
    await open(tester);
    await tester.tap(find.text('주행 종료하기'));
    await settleScreen(tester);
    expect(drafts.saved, isNotNull);
    await cover(tester);
    await tester.pump(const Duration(seconds: 181));
    expect(drafts.saved, isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('다른 화면에 가려져도 통신이 돌아오면 바로 보낸다', (tester) async {
    ride.network = Network.offline;
    drafts.saved = ReturnDraft(
      returnId: 'r',
      pressedAt: DateTime.now(),
      step: DraftStep.sending,
    );
    await open(tester);
    // 다음 차례가 멀어지게 여러 번 실패시킨다.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await cover(tester);
    ride.network = Network.normal;
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(ride.charges, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('다른 화면에 가려져도 통신이 돌아오면 반납을 끝낸다', (tester) async {
    ride.network = Network.offline;
    drafts.saved = ReturnDraft(
      returnId: 'r',
      pressedAt: DateTime.now(),
      step: DraftStep.sending,
    );
    await open(tester);
    await tester.pump(const Duration(seconds: 1));
    await cover(tester);
    ride.network = Network.normal;
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect((ride.charges, drafts.saved), (1, null));
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await settleScreen(tester);
    await settleScreen(tester);
    expect(find.textContaining('반납 완료').hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('다른 화면에 가려진 채 끝난 반납도 휴대폰에 남는다', (tester) async {
    Future<RideMemory> afterRestart() async {
      final memory = RideMemory(PrefsClient(prefs: prefs));
      await memory.load();
      return memory;
    }

    final pressedAt = DateTime.now();
    ride.network = Network.offline;
    drafts.saved = ReturnDraft(
      returnId: 'r',
      pressedAt: pressedAt,
      step: DraftStep.sending,
    );
    await open(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(
      (await afterRestart()).startedAt?.millisecondsSinceEpoch,
      ride.rideStartedAt.millisecondsSinceEpoch,
    );
    await cover(tester);
    ride.network = Network.normal;
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(ride.charges, 1);
    expect(shown, [
      OnRide(ride.rideStartedAt),
      ReturnPending(pressedAt: pressedAt, isOffline: true),
      const RideEnded(minutes: 13),
    ]);
    expect((await afterRestart()).returned?.receipt.minutes, 13);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('앱을 다시 켜면 떠 있던 주행 표시를 건드리지 않는다', (tester) async {
    await open(tester);
    expect(shown, hasLength(1));
    final memory = RideMemory(PrefsClient(prefs: prefs));
    await memory.load();
    ride = FakeServer(rideStartedAt: memory.startedAt);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      koreanApp(withParts(const PhonePage(), memory: memory)),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(shown, hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('새로 타면 새 주행을 보인다', (tester) async {
    await open(tester);
    final notifier = ProviderScope.containerOf(
      tester.element(find.byType(ReturnView)),
    ).read(returnProvider.notifier);
    await notifier.pressReturn();
    await notifier.closeGuide();
    expect(shown, hasLength(1), reason: '찍는 동안에는 타는 중이다');
    unawaited(notifier.takePhoto(const ParkingPhoto('a')));
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 1));
    await settleScreen(tester);
    final again = find.text('확인');
    await tester.ensureVisible(again);
    await tester.tap(again);
    await tester.pump();
    expect(shown, [
      isA<OnRide>(),
      const RideEnded(minutes: 13),
      OnRide(ride.rideStartedAt),
    ]);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('서버가 꺼져 있으면 알리고, 눌러서 다시 잇는다', (tester) async {
    feedback.problem = Failure.denied;
    await open(tester);
    final off = find.textContaining('서버에 연결 안 됨: 앱 토큰이 거절됨');
    expect(off, findsOneWidget);
    feedback.problem = null;
    await tester.tap(off);
    await tester.pumpAndSettle();
    expect(off, findsNothing);
  });

  testWidgets('AI의 답을 보이고 의견을 사진 번호와 함께 넘긴다', (tester) async {
    await open(tester);
    feedback.shown.add(const Judged('보도 위', seconds: 1.5, photoId: 'shot-1'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('보도 위'), findsOneWidget);
    await tester.tap(find.text('틀려요'));
    await tester.pump();
    expect(feedback.labels, [('shot-1', false)]);

    feedback.shown.add(null);
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('보도 위'), findsNothing);
  });

  testWidgets('위험한 고장을 신고하고 주행을 끝내면 반납이 시작된다', (tester) async {
    tester.platformDispatcher.localesTestValue = [const Locale('ko')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final router = appRouter(
      ride: (_) => const PhonePage(),
      faultReport: (_) => const FaultReportPage(),
      places: (_) => const PlaceSearchPage(),
      parkings: (_) => const ParkingHistoryPage(),
      parking: ParkingRecordPage.new,
      scan: (_) => const ScanPage(),
      bike: BikePage.new,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(withParts(ReturnAssistantApp(router: router)));
    await tester.pump();
    for (final button in ['고장 신고', '브레이크', '신고하기', '주행 종료하기']) {
      await tester.tap(find.text(button).hitTestable());
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    expect(find.text('반납 사진 촬영'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
