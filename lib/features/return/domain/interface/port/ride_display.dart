import '../../value_object/ride_status.dart';

/// 잠금 화면처럼 앱 밖에서 주행을 보인다. 보이지 못해도 주행과 반납은 그대로
/// 이어져야 하므로 오류를 밖으로 던지지 않는다.
abstract interface class RideDisplay {
  /// 이용자가 스스로 주행을 시작할 때 부른다. 허락을 받아야 하는 휴대폰은
  /// 까닭을 알 수 있는 이때 묻는다.
  Future<void> prepare();

  /// [OnRide]는 새로 띄우고, 나머지는 떠 있는 것만 바꾼다. 이용자가 지운
  /// 것을 같은 주행에서 다시 띄우지 않는다.
  void show(RideStatus status);
}
