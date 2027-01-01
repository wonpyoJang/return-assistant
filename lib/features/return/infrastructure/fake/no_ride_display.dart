import '../../domain/interface/port/ride_display.dart';
import '../../domain/value_object/ride_status.dart';

/// 앱 밖에 보일 자리가 없는 웹 데모에서 쓴다.
class NoRideDisplay implements RideDisplay {
  const NoRideDisplay();

  @override
  Future<void> prepare() async {}

  @override
  void show(RideStatus status) {}
}
