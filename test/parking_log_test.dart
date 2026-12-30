import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/parking_log/domain/entity/parking_log.dart';
import 'package:return_assistant/features/parking_log/domain/entity/parking_record.dart';
import 'package:return_assistant/features/parking_log/domain/value_object/parking_rule.dart';

ParkingRecord _record(Set<ParkingRule>? broken) => ParkingRecord(
  returnId: 'r',
  parkedAt: DateTime.utc(2026, 12, 30),
  minutes: 3,
  fare: 1000,
  broken: broken,
);

void main() {
  test('네 규칙을 모두 지키면 100점이다', () {
    expect(ParkingRule.values.map((rule) => rule.points), [40, 30, 20, 10]);
    expect(_record({}).score, 100);
  });

  test('어긴 규칙마다 점수를 빼고, 모두 어기면 0점이다', () {
    expect(_record({ParkingRule.road}).score, 80);
    expect(_record({ParkingRule.tactilePaving, ParkingRule.road}).score, 40);
    expect(_record({...ParkingRule.values}).score, 0);
  });

  test('확인하지 못한 기록은 0점이 아니라 점수가 없다', () {
    expect(_record(null).score, isNull);
    expect(ParkingLog([_record(null)]).myScore, isNull);
    expect(const ParkingLog().myScore, isNull);
  });

  test('내 점수는 점수가 있는 최근 열 번의 평균이다', () {
    final fine = _record({});
    final log = ParkingLog([
      _record({ParkingRule.road}),
      _record(null),
      for (var i = 0; i < 9; i++) fine,
      _record({...ParkingRule.values}),
    ]);
    expect(log.myScore, 98);
  });
}
