@TestOn('vm')
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/assembly/phone_bike_check.dart';
import 'package:return_assistant/app/assembly/phone_fault_report.dart';
import 'package:return_assistant/app/assembly/phone_parking_log.dart';
import 'package:return_assistant/app/assembly/phone_place_search.dart';
import 'package:return_assistant/app/assembly/phone_ride.dart';
import 'package:return_assistant/core/api_client.dart';
import 'package:return_assistant/core/connection/connection.dart';
import 'package:return_assistant/core/prefs_client.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/bike_check/domain/value_object/bike_number.dart';
import 'package:return_assistant/features/fault_report/domain/entity/fault_report.dart';
import 'package:return_assistant/features/fault_report/domain/value_object/fault_part.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/bike_check/application/bike_check_parts.dart';
import 'package:return_assistant/features/fault_report/application/fault_report_parts.dart';
import 'package:return_assistant/features/parking_log/application/parking_log_parts.dart';
import 'package:return_assistant/features/place_search/application/place_search_parts.dart';
import 'package:return_assistant/features/return/application/return_parts.dart';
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
        ...phoneParkingLog,
      ],
    );
    expect(app.read(parkingJudgeProvider), isA<ServerJudge>());
    expect(app.read(deviceNoticeProvider), isA<ServerNotice>());
    expect(app.read(returnServerProvider), isA<ReportingServer>());
    expect(app.read(answerFeedbackProvider), isA<ServerFeedback>());
    for (final part in [
      parkingJudgeProvider,
      draftRepositoryProvider,
      faultServerProvider,
      bikeServerProvider,
      placeServerProvider,
      recentWordsRepositoryProvider,
      returnLogProvider,
      parkingLogRepositoryProvider,
    ]) {
      expect(app.read(part), same(app.read(part)));
    }
  });

  test('가짜 대여 서버도 휴대폰의 통신이 끊기면 닿지 못한다', () async {
    final phone = StreamController<bool>.broadcast();
    final app = ProviderContainer.test(
      overrides: [
        apiClientProvider.overrideWithValue(
          ApiClient(Uri.parse('https://example.invalid/'), token: 'test'),
        ),
        connectionProvider.overrideWithValue(_Phone(phone.stream)),
        prefsClientProvider.overrideWithValue(
          PrefsClient(prefs: MemoryPrefs()),
        ),
        ...phoneRide,
        ...phoneFaultReport,
        ...phoneBikeCheck,
        ...phonePlaceSearch,
        ...phoneParkingLog,
      ],
    )..listen(isOnlineProvider, (_, _) {});
    phone.add(false);
    final (ride, bike, places, fault) = await (
      app
          .read(returnServerProvider)
          .finish(ReturnDraft(returnId: 'r', pressedAt: DateTime.now())),
      app.read(bikeServerProvider).find(BikeNumber.tryParse('A1234')!),
      app.read(placeServerProvider).near(limit: 1),
      app
          .read(faultServerProvider)
          .send(FaultReport('f').toggle(FaultPart.values.first)),
    ).wait;
    expect([ride, bike, places], everyElement(isA<Failed<Object?, Failure>>()));
    expect(fault, Failure.unreachable);
  });
}

class _Phone implements Connection {
  const _Phone(this.online);

  @override
  final Stream<bool> online;
}
