import 'package:return_assistant/core/result.dart';

import '../../domain/entity/parking_log.dart';
import '../../domain/entity/parking_record.dart';
import '../../domain/interface/repository/parking_log_repository.dart';
import '../../domain/value_object/parking_rule.dart';
import '../dto/parking_record_dto.dart';
import 'parking_log_client.dart';

/// 휴대폰에 남긴다.
class DeviceParkingLog implements ParkingLogRepository {
  DeviceParkingLog(this._client);

  /// 한 화면에 보이는 만큼만 읽는다. 더 오래된 기록도 지우지는 않는다.
  static const shown = 100;

  final ParkingLogClient _client;

  @override
  Future<ParkingLog?> load() async => switch (await _client.newest(shown)) {
    Ok(:final value) => ParkingLog([for (final dto in value) dto.toRecord()]),
    Failed() => null,
  };

  @override
  Future<bool> save(ParkingRecord record) async =>
      await _client.put(ParkingRecordDto.of(record)) == null;

  @override
  Future<bool> correct(String returnId, Set<ParkingRule> broken) async =>
      await _client.correct(returnId, ParkingRecordDto.namesOf(broken)) == null;

  @override
  Future<bool> remove(String returnId) async =>
      await _client.delete(returnId) == null;
}
