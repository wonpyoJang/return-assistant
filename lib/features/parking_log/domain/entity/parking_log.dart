import 'package:equatable/equatable.dart';

import 'parking_record.dart';

/// 이 휴대폰에 남은 주차 기록.
class ParkingLog extends Equatable {
  const ParkingLog([this.records = const []]);

  /// 내 주차 점수에 넣는 횟수.
  static const averaged = 10;

  /// 새것부터.
  final List<ParkingRecord> records;

  /// 점수가 있는 최근 [averaged]번의 평균. 점수가 하나도 없으면 null이다.
  int? get myScore {
    final scores = records
        .map((record) => record.score)
        .nonNulls
        .take(averaged)
        .toList();
    if (scores.isEmpty) return null;
    return (scores.reduce((a, b) => a + b) / scores.length).round();
  }

  ParkingRecord? find(String returnId) =>
      records.where((record) => record.returnId == returnId).firstOrNull;

  @override
  List<Object?> get props => [records];
}
