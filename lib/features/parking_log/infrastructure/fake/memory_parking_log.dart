import '../../domain/entity/parking_log.dart';
import '../../domain/entity/parking_record.dart';
import '../../domain/interface/repository/parking_log_repository.dart';
import '../../domain/value_object/parking_rule.dart';

/// 웹 데모의 기록. 페이지를 닫으면 사라진다.
class MemoryParkingLog implements ParkingLogRepository {
  MemoryParkingLog([Iterable<ParkingRecord> records = const []])
    : _records = {for (final record in records) record.returnId: record};

  final Map<String, ParkingRecord> _records;

  @override
  Future<ParkingLog?> load() async => ParkingLog(
    _records.values.toList()..sort((a, b) => b.parkedAt.compareTo(a.parkedAt)),
  );

  @override
  Future<bool> save(ParkingRecord record) async {
    _records[record.returnId] = record;
    return true;
  }

  @override
  Future<bool> correct(String returnId, Set<ParkingRule> broken) async {
    if (_records[returnId] case final record?) {
      _records[returnId] = ParkingRecord(
        returnId: returnId,
        parkedAt: record.parkedAt,
        minutes: record.minutes,
        fare: record.fare,
        broken: broken,
      );
    }
    return true;
  }

  @override
  Future<bool> remove(String returnId) async {
    _records.remove(returnId);
    return true;
  }
}
