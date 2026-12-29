import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app/bike_page.dart';
import 'app/demo_page.dart';
import 'app/fake_fault_camera.dart';
import 'app/fault_report_page.dart';
import 'app/router.dart';
import 'app/splash.dart';
import 'core/prefs_client.dart';
import 'core/theme.dart';
import 'features/fault_report/infrastructure/fake/fake_fault_server.dart';
import 'features/return/infrastructure/device/device_draft_repository.dart';
import 'features/return/infrastructure/device/draft_client.dart';
import 'features/return/infrastructure/fake/fake_world.dart';
import 'l10n/generated/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final server = FakeServer();
  final drafts = DeviceDraftRepository(DraftClient(PrefsClient()));
  final faults = FakeFaultServer(
    isOffline: () => server.network == Network.offline,
  );
  final splash = await SplashMotion.load();
  runApp(
    ReturnAssistantApp(
      router: appRouter(
        frame: (screen) => DemoPage(
          server: server,
          drafts: drafts,
          faults: faults,
          splash: splash,
          screen: screen,
        ),
        ride: (_) => const DemoRide(),
        faultReport: (_) => const FaultReportPage(camera: FakeFaultCamera.new),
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
      routerConfig: router,
    );
  }
}
