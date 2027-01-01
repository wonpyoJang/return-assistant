import 'package:flutter_riverpod/misc.dart';
import 'package:return_assistant/core/connection/connection.dart';
import 'package:return_assistant/core/prefs_client.dart';
import 'package:return_assistant/features/return/application/return_parts.dart';
import 'package:return_assistant/features/return/domain/service/return_policy.dart';
import 'package:return_assistant/features/return/infrastructure/device/device_draft_repository.dart';
import 'package:return_assistant/features/return/infrastructure/device/draft_client.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/features/return/infrastructure/fake/no_notice.dart';
import 'package:return_assistant/features/return/infrastructure/fake/no_ride_display.dart';

import '../fake_ride.dart';
import '../parking_log_link.dart';

/// 웹 데모의 주행과 반납. 조작판이 바꾸는 [judge], [server], [stage]를 받아
/// 앱을 껐다 켜도 이어지게 한다.
List<Override> demoRide({
  required FakeJudge judge,
  required FakeServer server,
  required RolloutStage Function() stage,
}) => [
  parkingJudgeProvider.overrideWithValue(judge),
  returnPolicyProvider.overrideWithValue(() => ReturnPolicy(stage: stage())),
  returnServerProvider.overrideWithValue(server),
  fakeRideProvider.overrideWithValue(server),
  connectionProvider.overrideWithValue(server),
  // 조작판에서 끊은 것을 다른 가짜 서버도 바로 안다.
  isOfflineProvider.overrideWithValue(() => server.network == Network.offline),
  draftRepositoryProvider.overrideWith(
    (ref) => DeviceDraftRepository(DraftClient(ref.watch(prefsClientProvider))),
  ),
  returnLogProvider.overrideWith(ParkingLogLink.new),
  deviceNoticeProvider.overrideWithValue(const NoNotice()),
  rideDisplayProvider.overrideWithValue(const NoRideDisplay()),
];
