import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app/assembly/phone_bike_check.dart';
import 'app/assembly/phone_fault_report.dart';
import 'app/assembly/phone_place_search.dart';
import 'app/bike_page.dart';
import 'app/demo_page.dart';
import 'app/demo_ride_page.dart';
import 'app/fake_fault_camera.dart';
import 'app/fault_report_page.dart';
import 'app/parking_pages.dart';
import 'app/place_search_page.dart';
import 'app/router.dart';
import 'app/splash.dart';
import 'core/theme.dart';
import 'features/return/infrastructure/fake/fake_world.dart';
import 'l10n/generated/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final server = FakeServer();
  final splash = await SplashMotion.load();
  runApp(
    ReturnAssistantApp(
      router: appRouter(
        frame: (screen) => DemoPage(
          server: server,
          // 휴대폰 앱에서도 서버가 가짜인 기능이라 같은 의존성을 쓴다.
          parts: [...phoneFaultReport, ...phoneBikeCheck, ...phonePlaceSearch],
          splash: splash,
          screen: screen,
        ),
        ride: (_) => const DemoRide(),
        faultReport: (_) => const FaultReportPage(camera: FakeFaultCamera.new),
        places: (_) => const PlaceSearchPage(),
        parkings: (_) => const ParkingHistoryPage(),
        parking: ParkingRecordPage.new,
        scan: (_) => const ScanPage(),
        bike: BikePage.new,
      ),
    ),
  );
}

class ReturnAssistantApp extends StatelessWidget {
  const ReturnAssistantApp({required this.router, super.key});
  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      highContrastTheme: appTheme(Brightness.light, strong: true),
      highContrastDarkTheme: appTheme(Brightness.dark, strong: true),
      routerConfig: router,
    );
  }
}
