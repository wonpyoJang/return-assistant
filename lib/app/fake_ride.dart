import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/connection/connection.dart';
import '../features/return/infrastructure/fake/fake_world.dart';
import 'ride_memory.dart';

/// 대여는 진짜가 없어 「새로 타기」까지 가짜가 맡는다.
final fakeRideProvider = Provider(
  (ref) => FakeServer(
    rideStartedAt: ref.watch(rideMemoryProvider).startedAt,
    isOffline: ref.watch(isOfflineProvider),
  ),
);

/// 가짜 서버도 휴대폰의 통신이 끊기면 닿지 못한 것으로 답한다.
final isOfflineProvider = Provider(
  (ref) =>
      () => !ref.read(isOnlineProvider),
);

/// 자전거 확인에서 보인 요금이 주행 화면의 요금과 다르면 안 된다.
final fakeFarePerMinute = FakeServer.fareRule.perMinute;
