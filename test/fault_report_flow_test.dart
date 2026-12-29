import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:return_assistant/core/prefs_client.dart';
import 'package:return_assistant/app/demo_page.dart';
import 'package:return_assistant/app/fake_fault_camera.dart';
import 'package:return_assistant/app/fault_report_page.dart';
import 'package:return_assistant/app/router.dart';
import 'package:return_assistant/features/fault_report/domain/value_object/fault_part.dart';
import 'package:return_assistant/features/fault_report/infrastructure/fake/fake_fault_server.dart';
import 'package:return_assistant/features/return/infrastructure/device/device_draft_repository.dart';
import 'package:return_assistant/features/return/infrastructure/device/draft_client.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/main.dart';

import 'memory_prefs.dart';

/// 주행 화면에서 신고를 열고 닫는 길을 웹 데모로 끝까지 눌러 본다.
void main() {
  late FakeServer server;
  late FakeFaultServer faults;
  late GoRouter router;

  setUp(() {
    server = FakeServer();
    final drafts = DeviceDraftRepository(
      DraftClient(PrefsClient(prefs: MemoryPrefs())),
    );
    faults = FakeFaultServer(
      isOffline: () => server.network == Network.offline,
    );
    router = appRouter(
      frame: (screen) => DemoPage(
        server: server,
        drafts: drafts,
        faults: faults,
        screen: screen,
      ),
      ride: (_) => const DemoRide(),
      faultReport: (_) => const FaultReportPage(camera: FakeFaultCamera.new),
    );
  });
  tearDown(() => router.dispose());

  /// 주행 화면의 시계가 계속 돌아 pumpAndSettle은 끝나지 않는다.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await settle(tester);
  }

  Future<void> open(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1200, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = [const Locale('ko')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(ReturnAssistantApp(router: router));
    await settle(tester);
    await tap(tester, '고장 신고');
    expect(find.text('어디가 이상한가요?'), findsOneWidget);
    expect(find.text('새로 타기'), findsOneWidget, reason: '조작판은 남는다');
  }

  testWidgets('위험한 고장을 신고하고 주행을 끝내면 반납이 시작된다', (tester) async {
    await open(tester);
    await tap(tester, '브레이크');
    await tap(tester, '신고하기');
    expect(find.textContaining('그만 타 주세요'), findsOneWidget);
    expect(faults.reports, hasLength(1));
    await tap(tester, '주행 종료하기');
    expect(find.text('반납 사진 촬영'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('위험하지 않은 고장이면 하던 주행으로 돌아간다', (tester) async {
    await open(tester);
    await tap(tester, '페달·체인');
    await tap(tester, '신고하기');
    await tap(tester, '확인');
    expect(find.text('주행 종료하기'), findsOneWidget);
    expect(find.text('반납 사진 촬영'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('쓰다가 닫고 다시 열면 새 신고를 쓴다', (tester) async {
    await open(tester);
    await tap(tester, '브레이크');
    expect(find.textContaining('위험할 수'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tap(tester, '고장 신고');
    expect(find.textContaining('위험할 수'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('통신이 끊기면 고른 것을 두고 다시 보낼 수 있다', (tester) async {
    server.network = Network.offline;
    await open(tester);
    await tap(tester, '바퀴');
    await tap(tester, '신고하기');
    expect(find.text('신고를 보내지 못했어요'), findsOneWidget);
    expect(find.text('바퀴'), findsOneWidget);
    server.network = Network.normal;
    await tap(tester, '다시 보내기');
    expect(find.textContaining('그만 타 주세요'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final (network, part, reason) in [
    (Network.offline, '페달·체인', '쓰던 신고가 사라진다'),
    (Network.normal, '브레이크', '경고를 못 보고 계속 타게 된다'),
  ]) {
    testWidgets('$part: 「신고하기」 자리를 한 번 더 눌러도 주행으로 가지 않는다', (tester) async {
      server.network = network;
      await open(tester);
      await tap(tester, part);
      final send = tester.getCenter(find.text('신고하기'));
      await tester.tapAt(send);
      await settle(tester);
      expect(find.text('신고하기'), findsNothing);
      await tester.tapAt(send);
      await settle(tester);
      expect(find.text('고장 신고'), findsNothing, reason: reason);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('사진을 붙여 보내고, 촬영에서 뒤로 가면 쓰던 신고로 돌아온다', (tester) async {
    await open(tester);
    await tap(tester, '바퀴');
    await tap(tester, '사진 찍기');
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('사진 찍기'), findsOneWidget);
    await tap(tester, '사진 찍기');
    await tester.tap(find.byTooltip('사진 찍기'));
    await settle(tester);
    expect(find.text('사진 1장을 붙였어요'), findsOneWidget);
    await tap(tester, '신고하기');
    expect(find.text('1장'), findsOneWidget);
    expect(faults.reports.values.single.photo, 'fake.jpg');
    expect(faults.reports.values.single.parts, {FaultPart.wheel});
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('보내는 동안에는 뒤로 갈 수 없다', (tester) async {
    await open(tester);
    await tap(tester, '브레이크');
    await tester.tap(find.text('신고하기'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.textContaining('그만 타 주세요'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final button in ['앱 끄기', '새로 타기']) {
    testWidgets('신고하다가 「$button」를 누르면 신고를 닫는다', (tester) async {
      await open(tester);
      await tap(tester, button);
      if (button == '앱 끄기') await tap(tester, '앱 다시 켜기');
      expect(find.text('어디가 이상한가요?'), findsNothing);
      expect(find.text('주행 종료하기'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
