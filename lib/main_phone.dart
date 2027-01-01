import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/assembly/phone_bike_check.dart';
import 'app/assembly/phone_fault_report.dart';
import 'app/assembly/phone_parking_log.dart';
import 'app/assembly/phone_place_search.dart';
import 'app/assembly/phone_ride.dart';
import 'app/bike_page.dart';
import 'app/catch_errors.dart';
import 'app/fault_report_page.dart';
import 'app/launch.dart';
import 'app/phone_page.dart';
import 'app/parking_pages.dart';
import 'app/place_search_page.dart';
import 'app/ride_memory.dart';
import 'app/router.dart';
import 'app/splash.dart';
import 'core/api_client.dart';
import 'core/connection/connection.dart';
import 'core/connection/phone_connection.dart';
import 'core/error_log.dart';
import 'core/prefs_client.dart';
import 'core/sound/phone_sound.dart';
import 'core/sound/sound.dart';
import 'main.dart';

/// 저장소에 남지 않게 빌드할 때 넘긴다. 시크릿은 앱 파일에서 꺼낼 수
/// 있으므로 혼자 시험하는 앱에만 쓴다.
const _url = String.fromEnvironment('JUDGE_URL');
const _token = String.fromEnvironment('JUDGE_TOKEN');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  catchErrors(ErrorLog(PrefsClient()));
  if (!_url.startsWith('https://') || _token.isEmpty) {
    throw StateError('JUDGE_URL(https)과 JUDGE_TOKEN을 넘겨야 한다');
  }
  final launch = Launch();
  final memory = RideMemory(PrefsClient());
  // 저장소가 답하지 않아도 앱은 켜져야 한다.
  final (splash, _) = await (
    SplashMotion.load(),
    memory.load().timeout(const Duration(seconds: 1), onTimeout: () {}),
  ).wait;
  runApp(
    ProviderScope(
      overrides: [
        apiClientProvider.overrideWith(
          (_) => ApiClient(Uri.parse(_url), token: _token),
        ),
        connectionProvider.overrideWithValue(const PhoneConnection()),
        soundProvider.overrideWithValue(const PhoneSound()),
        rideMemoryProvider.overrideWithValue(memory),
        ...phoneRide,
        ...phoneFaultReport,
        ...phoneBikeCheck,
        ...phonePlaceSearch,
        ...phoneParkingLog,
      ],
      child: ReturnAssistantApp(
        router: appRouter(
          launch: launch,
          frame: (screen) => AppSplash(motion: splash, child: screen),
          ride: (_) => const PhonePage(),
          faultReport: (_) => const FaultReportPage(),
          places: (_) => const PlaceSearchPage(),
          parkings: (_) => const ParkingHistoryPage(),
          parking: ParkingRecordPage.new,
          scan: (_) => const ScanPage(),
          bike: BikePage.new,
        ),
      ),
    ),
  );
}
