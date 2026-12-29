@TestOn('vm')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/assembly/phone_bike_check.dart';
import 'package:return_assistant/app/assembly/phone_fault_report.dart';
import 'package:return_assistant/app/assembly/phone_place_search.dart';
import 'package:return_assistant/app/assembly/phone_ride.dart';
import 'package:return_assistant/core/api_client.dart';
import 'package:return_assistant/core/prefs_client.dart';
import 'package:return_assistant/features/bike_check/application/bike_check_parts.dart';
import 'package:return_assistant/features/fault_report/application/fault_report_parts.dart';
import 'package:return_assistant/features/place_search/application/place_search_parts.dart';
import 'package:return_assistant/features/return/application/return_parts.dart';
import 'package:return_assistant/features/return/infrastructure/device/phone_connection.dart';
import 'package:return_assistant/features/return/infrastructure/server/server_feedback.dart';
import 'package:return_assistant/features/return/infrastructure/server/server_judge.dart';
import 'package:return_assistant/features/return/infrastructure/server/server_notice.dart';
import 'package:riverpod/riverpod.dart';

import 'memory_prefs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('아이폰 앱은 서버와 이어진 부품을 쓰고 한 번만 만든다', () {
    final app = ProviderContainer.test(
      overrides: [
        apiClientProvider.overrideWithValue(
          ApiClient(Uri.parse('https://example.invalid/'), token: 'test'),
        ),
        prefsClientProvider.overrideWithValue(
          PrefsClient(prefs: MemoryPrefs()),
        ),
        ...phoneRide,
        ...phoneFaultReport,
        ...phoneBikeCheck,
        ...phonePlaceSearch,
      ],
    );
    expect(app.read(parkingJudgeProvider), isA<ServerJudge>());
    expect(app.read(deviceNoticeProvider), isA<ServerNotice>());
    expect(app.read(returnServerProvider), isA<ReportingServer>());
    expect(app.read(connectionSignalProvider), isA<PhoneConnection>());
    expect(app.read(answerFeedbackProvider), isA<ServerFeedback>());
    for (final part in [
      parkingJudgeProvider,
      draftRepositoryProvider,
      faultServerProvider,
      bikeServerProvider,
      placeServerProvider,
      recentWordsRepositoryProvider,
    ]) {
      expect(app.read(part), same(app.read(part)));
    }
  });
}
