import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/result.dart';
import '../features/place_search/application/state/chosen_place_notifier.dart';
import '../features/return/application/return_parts.dart';
import '../features/return/application/state/late_notice_notifier.dart';
import '../features/return/application/state/return_notifier.dart';
import '../features/return/application/state/return_state.dart';
import '../features/return/domain/value_object/ride_status.dart';
import 'fake_ride.dart';
import 'ride_memory.dart';

/// 주행 화면이 떠 있는 동안 주행과 반납의 결과를 휴대폰에 남기고 잠금 화면에
/// 보인다.
final rideKeeperProvider = Provider<void>((ref) {
  final memory = ref.watch(rideMemoryProvider);
  final display = ref.watch(rideDisplayProvider);
  final startedAt = ref.watch(fakeRideProvider).rideStartedAt;
  if (memory.startedAt != startedAt) {
    memory.start(startedAt);
    display.show(OnRide(startedAt));
  }
  ref.listen(returnProvider, (before, state) {
    if (state is Returned) memory.finish(state);
    final status = _statusOf(state);
    if (status != null && status != _statusOf(before)) display.show(status);
  });
});

/// 앞 주행의 것을 모두 비우고 새로 탄다. [startedAt]이 없으면 타고 있던
/// 것처럼 시작한다.
void startRide(WidgetRef ref, {DateTime? startedAt}) {
  final ride = ref.read(fakeRideProvider)..newRide(startedAt: startedAt);
  ref.read(rideMemoryProvider).start(ride.rideStartedAt);
  final display = ref.read(rideDisplayProvider);
  final status = OnRide(ride.rideStartedAt);
  unawaited(display.prepare().then((_) => display.show(status)));
  ref.read(lateNoticeProvider.notifier).clear();
  ref.read(chosenPlaceProvider.notifier).clear();
  ref
    ..invalidate(returnProvider)
    ..invalidate(rideKeeperProvider);
}

/// 잠금 화면을 바꿀 것이 없으면 null이다. 사진을 찍다가 주행으로 돌아올 수
/// 있어 서버가 받을 때까지는 타는 중으로 둔다.
RideStatus? _statusOf(ReturnState? state) => switch (state) {
  Unsent(:final failure?, :final draft) => ReturnPending(
    pressedAt: draft.pressedAt,
    isOffline: switch (failure) {
      Failure.unreachable || Failure.disconnected || Failure.closed => true,
      _ => false,
    },
  ),
  Returned(:final receipt) => RideEnded(minutes: receipt.minutes),
  _ => null,
};
