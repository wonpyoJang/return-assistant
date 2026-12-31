import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:return_assistant/app/assembly/phone_bike_check.dart';
import 'package:return_assistant/app/assembly/phone_place_search.dart';
import 'package:return_assistant/app/bike_page.dart';
import 'package:return_assistant/app/demo_page.dart';
import 'package:return_assistant/app/demo_ride_page.dart';
import 'package:return_assistant/app/fake_fault_camera.dart';
import 'package:return_assistant/app/fault_report_page.dart';
import 'package:return_assistant/app/launch.dart';
import 'package:return_assistant/app/parking_pages.dart';
import 'package:return_assistant/app/place_search_page.dart';
import 'package:return_assistant/app/router.dart';
import 'package:return_assistant/core/prefs_client.dart';
import 'package:return_assistant/features/fault_report/application/fault_report_parts.dart';
import 'package:return_assistant/features/fault_report/infrastructure/fake/fake_fault_server.dart';
import 'package:return_assistant/features/return/infrastructure/device/device_draft_repository.dart';
import 'package:return_assistant/features/return/infrastructure/device/draft_client.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/main.dart';

import 'memory_prefs.dart';

/// 웹 데모를 통째로 띄워 여러 화면을 끝까지 눌러 본다.
class Demo {
  Demo({this.launch});

  /// 휴대폰 앱처럼 켠 링크를 가린다.
  final Launch? launch;
  final server = FakeServer();
  final _prefs = PrefsClient(prefs: MemoryPrefs());
  late final drafts = DeviceDraftRepository(DraftClient(_prefs));
  late final faults = FakeFaultServer(
    isOffline: () => server.network == Network.offline,
  );
  late final GoRouter router = appRouter(
    frame: (screen) => DemoPage(
      server: server,
      parts: [
        prefsClientProvider.overrideWithValue(_prefs),
        faultServerProvider.overrideWithValue(faults),
        ...phoneBikeCheck,
        ...phonePlaceSearch,
      ],
      screen: screen,
    ),
    ride: (_) => const DemoRide(),
    faultReport: (_) => const FaultReportPage(camera: FakeFaultCamera.new),
    places: (_) => const PlaceSearchPage(),
    parkings: (_) => const ParkingHistoryPage(),
    parking: ParkingRecordPage.new,
    scan: (_) => const ScanPage(),
    bike: BikePage.new,
    launch: launch,
  );

  String get place => router.routerDelegate.currentConfiguration.uri.path;

  /// [link]가 있으면 꺼져 있던 앱을 그 링크로 켠다.
  Future<void> open(WidgetTester tester, {String? link}) async {
    tester.view
      ..physicalSize = const Size(1200, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final device = tester.platformDispatcher
      ..localesTestValue = [const Locale('ko')];
    addTearDown(device.clearLocalesTestValue);
    if (link != null) {
      device.defaultRouteNameTestValue = link;
      addTearDown(device.clearDefaultRouteNameTestValue);
    }
    addTearDown(router.dispose);
    await tester.pumpWidget(ReturnAssistantApp(router: router));
    await settle(tester);
  }

  /// 켜져 있는 앱에 링크가 들어온다.
  Future<void> link(WidgetTester tester, String path) async {
    await tester.binding.handlePushRoute(path);
    await settle(tester);
  }

  /// 주행 화면의 시계가 계속 돌아 pumpAndSettle은 끝나지 않는다.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).hitTestable());
    await settle(tester);
  }
}
