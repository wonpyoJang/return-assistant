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

  final ParkingLogClient _client;

  @override
  Future<ParkingLog?> load(int count) async =>
      switch (await _client.newestScored(ParkingLog.averaged)) {
        Ok(:final value) => more(
          ParkingLog(
            const [],
            averagedScores: [for (final dto in value) ?dto.toRecord().score],
          ),
          count,
        ),
        Failed() => null,
      };

  /// 하나 더 읽어 뒤에 남은 것이 있는지 안다.
  @override
  Future<ParkingLog?> more(ParkingLog log, int count) async {
    final last = log.records.lastOrNull;
    final answer = await _client.newest(
      count + 1,
      after: last == null ? null : ParkingRecordDto.of(last),
    );
    return switch (answer) {
      Ok(:final value) => log.followedBy([
        for (final dto in value.take(count)) dto.toRecord(),
      ], hasMore: value.length > count),
      Failed() => null,
    };
  }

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
