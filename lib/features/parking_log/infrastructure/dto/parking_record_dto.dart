import '../../domain/entity/parking_record.dart';
import '../../domain/value_object/parking_rule.dart';

/// 휴대폰에 남기는 한 줄. 앱을 배포한 뒤에 이름을 바꾸면 남은 기록을 잃는다.
/// 약속과 다르면 [FormatException]을 던진다.
class ParkingRecordDto {
  const ParkingRecordDto({
    required this.returnId,
    required this.parkedAtMs,
    required this.minutes,
    required this.fare,
    required this.broken,
  });

  ParkingRecordDto.of(ParkingRecord record)
    : returnId = record.returnId,
      parkedAtMs = record.parkedAt.millisecondsSinceEpoch,
      minutes = record.minutes,
      fare = record.fare,
      broken = switch (record.broken) {
        null => null,
        final broken => namesOf(broken),
      };

  final String returnId;
  final int parkedAtMs;
  final int minutes;
  final int fare;

  /// 쉼표로 이은 이름. 모두 지켰으면 빈 글, 확인하지 못했으면 null이다.
  final String? broken;

  factory ParkingRecordDto.fromRow(Map<String, Object?> row) => switch (row) {
    {
      'return_id': final String returnId,
      'parked_at_ms': final int parkedAtMs,
      'minutes': final int minutes,
      'fare': final int fare,
      'broken': final String? broken,
    } =>
      ParkingRecordDto(
        returnId: returnId,
        parkedAtMs: parkedAtMs,
        minutes: minutes,
        fare: fare,
        broken: broken,
      ),
    _ => throw const FormatException('주차 기록의 항목이 빠졌거나 모양이 다르다'),
  };

  static String namesOf(Set<ParkingRule> broken) =>
      broken.map((rule) => rule.name).join(',');

  ParkingRecord toRecord() => ParkingRecord(
    returnId: returnId,
    parkedAt: DateTime.fromMillisecondsSinceEpoch(parkedAtMs, isUtc: true),
    minutes: minutes,
    fare: fare,
    broken: _rules(),
  );

  /// 모르는 이름을 빼고 읽으면 점수가 실제보다 높아지므로 점수를 매기지 않는다.
  Set<ParkingRule>? _rules() {
    final names = broken?.split(',').where((name) => name.isNotEmpty);
    if (names == null) return null;
    final rules = {
      for (final name in names) ?ParkingRule.values.asNameMap()[name],
    };
    return rules.length == names.length ? rules : null;
  }
}
