import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/place_search/application/state/chosen_place_notifier.dart';
import '../features/return/application/state/late_notice_notifier.dart';
import '../features/return/application/state/return_notifier.dart';
import '../features/return/application/state/return_state.dart';
import 'fake_ride.dart';
import 'ride_memory.dart';

/// 주행 화면이 떠 있는 동안 주행과 반납의 결과를 휴대폰에 남긴다.
final rideKeeperProvider = Provider<void>((ref) {
  final memory = ref.watch(rideMemoryProvider);
  final startedAt = ref.watch(fakeRideProvider).rideStartedAt;
  if (memory.startedAt != startedAt) memory.start(startedAt);
  ref.listen(returnProvider, (_, state) {
    if (state is Returned) memory.finish(state);
  });
});

/// 앞 주행의 것을 모두 비우고 새로 탄다. [startedAt]이 없으면 타고 있던
/// 것처럼 시작한다.
void startRide(WidgetRef ref, {DateTime? startedAt}) {
  final ride = ref.read(fakeRideProvider)..newRide(startedAt: startedAt);
  ref.read(rideMemoryProvider).start(ride.rideStartedAt);
  ref.read(lateNoticeProvider.notifier).clear();
  ref.read(chosenPlaceProvider.notifier).clear();
  ref
    ..invalidate(returnProvider)
    ..invalidate(rideKeeperProvider);
}
