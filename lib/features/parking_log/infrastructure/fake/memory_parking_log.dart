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
  Future<ParkingLog?> load(int count) async => more(
    ParkingLog(
      const [],
      averagedScores: [
        ..._newest.map((r) => r.score).nonNulls.take(ParkingLog.averaged),
      ],
    ),
    count,
  );

  @override
  Future<ParkingLog?> more(ParkingLog log, int count) async {
    final last = log.records.lastOrNull;
    final older = [
      for (final record in _newest)
        if (last == null || _newestFirst(record, last) > 0) record,
    ];
    return log.followedBy([
      ...older.take(count),
    ], hasMore: older.length > count);
  }

  List<ParkingRecord> get _newest =>
      _records.values.toList()..sort(_newestFirst);

  static int _newestFirst(ParkingRecord a, ParkingRecord b) =>
      switch (b.parkedAt.compareTo(a.parkedAt)) {
        0 => b.returnId.compareTo(a.returnId),
        final order => order,
      };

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

  /// 웹 데모의 카메라는 가짜라 찍은 사진이 없다.
  @override
  Future<bool> keepPhoto(String returnId, String path) async => false;

  @override
  Future<List<int>?> photo(String returnId) async => null;
}
