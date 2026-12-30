import 'package:equatable/equatable.dart';

import 'parking_record.dart';

/// 이 휴대폰에 남은 주차 기록.
class ParkingLog extends Equatable {
  const ParkingLog([this.records = const []]);

  /// 내 주차 점수에 넣는 횟수.
  static const averaged = 10;

  /// 새것부터.
  final List<ParkingRecord> records;

  /// 내 주차 점수에 들어간 점수. 새것부터.
  List<int> get averagedScores => [
    ...records.map((record) => record.score).nonNulls.take(averaged),
  ];

  /// [averagedScores]의 평균. 점수가 하나도 없으면 null이다.
  int? get myScore {
    final scores = averagedScores;
    if (scores.isEmpty) return null;
    return (scores.reduce((a, b) => a + b) / scores.length).round();
  }

  ParkingRecord? find(String returnId) =>
      records.where((record) => record.returnId == returnId).firstOrNull;

  @override
  List<Object?> get props => [records];
}
