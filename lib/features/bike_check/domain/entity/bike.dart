import 'package:equatable/equatable.dart';

import '../value_object/bike_number.dart';

/// 지금 빌릴 수 있는 자전거.
class Bike extends Equatable {
  const Bike(
    this.number, {
    required this.batteryPercent,
    required this.farePerMinute,
  });

  final BikeNumber number;
  final int batteryPercent;
  final int farePerMinute;

  @override
  List<Object?> get props => [number, batteryPercent, farePerMinute];
}
