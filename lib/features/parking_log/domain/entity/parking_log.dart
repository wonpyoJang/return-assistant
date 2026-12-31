import 'package:equatable/equatable.dart';

import 'parking_record.dart';

/// 이 휴대폰에 남은 주차 기록.
class ParkingLog extends Equatable {
  const ParkingLog(
    this.records, {
    this.averagedScores = const [],
    this.hasMore = false,
  });

  /// 내 주차 점수에 넣는 횟수.
  static const averaged = 10;

  /// 지금까지 읽은 기록. 새것부터.
  final List<ParkingRecord> records;

  /// 내 주차 점수에 들어간 점수. 새것부터 [averaged]개까지. 점수 없는 기록이
  /// 이어지면 [records]에 아직 없는 기록의 점수도 들어간다.
  final List<int> averagedScores;

  /// 아직 읽지 않은 더 오래된 기록이 있다.
  final bool hasMore;

  /// [averagedScores]의 평균. 점수가 하나도 없으면 null이다.
  int? get myScore {
    final scores = averagedScores;
    if (scores.isEmpty) return null;
    return (scores.reduce((a, b) => a + b) / scores.length).round();
  }

  /// 더 읽은 [older]를 뒤에 잇는다. 점수는 새 기록으로만 매겨 그대로다.
  ParkingLog followedBy(List<ParkingRecord> older, {required bool hasMore}) =>
      ParkingLog(
        [...records, ...older],
        averagedScores: averagedScores,
        hasMore: hasMore,
      );

  ParkingRecord? find(String returnId) =>
      records.where((record) => record.returnId == returnId).firstOrNull;

  @override
  List<Object?> get props => [records, averagedScores, hasMore];
}
