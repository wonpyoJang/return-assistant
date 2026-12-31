import 'package:equatable/equatable.dart';

import '../value_object/parking_rule.dart';

/// 끝난 반납 하나의 주차 기록. 위치는 담지 않고, 사진은
/// 저장소에 따로 묻는다.
class ParkingRecord extends Equatable {
  const ParkingRecord({
    required this.returnId,
    required this.parkedAt,
    required this.minutes,
    required this.fare,
    this.broken,
  });

  final String returnId;

  /// 반납을 누른 시각.
  final DateTime parkedAt;
  final int minutes;
  final int fare;

  /// 어긴 규칙. 모두 지켰으면 비어 있고, AI가 확인하지 못했으면 null이다.
  final Set<ParkingRule>? broken;

  /// 확인하지 못했으면 null이다. 0점과 다르다.
  int? get score => switch (broken) {
    null => null,
    final broken => [
      for (final rule in ParkingRule.values)
        if (!broken.contains(rule)) rule.points,
    ].fold<int>(0, (sum, points) => sum + points),
  };

  @override
  List<Object?> get props => [returnId, parkedAt, minutes, fare, broken];
}
