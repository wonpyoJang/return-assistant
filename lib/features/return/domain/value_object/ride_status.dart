import 'package:equatable/equatable.dart';

/// 앱을 열지 않은 사람에게 보일 주행의 모습.
sealed class RideStatus extends Equatable {
  const RideStatus();
}

final class OnRide extends RideStatus {
  const OnRide(this.startedAt);
  final DateTime startedAt;

  @override
  List<Object?> get props => [startedAt];
}

/// 반납을 보냈지만 서버가 아직 받지 못했다.
final class ReturnPending extends RideStatus {
  const ReturnPending({required this.pressedAt, required this.isOffline});

  /// 요금은 이때까지만 계산한다.
  final DateTime pressedAt;
  final bool isOffline;

  @override
  List<Object?> get props => [pressedAt, isOffline];
}

final class RideEnded extends RideStatus {
  const RideEnded({required this.minutes});
  final int minutes;

  @override
  List<Object?> get props => [minutes];
}
