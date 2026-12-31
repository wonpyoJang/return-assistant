import 'dart:typed_data';

import 'package:return_assistant/core/database_client.dart';
import 'package:return_assistant/core/result.dart';

import '../dto/parking_record_dto.dart';

/// 주차 기록을 저장하는 표의 이름과 모양을 아는 단 한 곳.
class ParkingLogClient {
  ParkingLogClient(this._database);

  static const file = 'parking_log.db';

  static const versions = [
    '''
    CREATE TABLE parkings (
      return_id TEXT PRIMARY KEY,
      parked_at_ms INTEGER NOT NULL,
      minutes INTEGER NOT NULL,
      fare INTEGER NOT NULL,
      broken TEXT
    )
    ''',
    'CREATE INDEX parkings_newest ON parkings (parked_at_ms, return_id)',
    // 목록을 읽을 때 사진까지 읽지 않도록 표를 나눈다.
    '''
    CREATE TABLE parking_photos (
      return_id TEXT PRIMARY KEY,
      jpeg BLOB NOT NULL
    )
    ''',
    // 기록만 지워지고 사진이 남는 일이 없도록 한 번에 지운다.
    '''
    CREATE TRIGGER parking_photos_follow AFTER DELETE ON parkings
    BEGIN
      DELETE FROM parking_photos WHERE return_id = OLD.return_id;
    END
    ''',
  ];

  final DatabaseClient _database;

  /// 안드로이드는 2MB가 넘는 줄을 읽지 못한다. 지금 사진은 1MB가 안 된다.
  static const photoLimit = 1900000;

  static const _newestFirst = 'ORDER BY parked_at_ms DESC, return_id DESC';

  /// [after]가 있으면 그보다 오래된 것만 읽는다. 몇 번째부터인지로 물으면 그
  /// 사이 더하거나 지운 만큼 밀려 겹치거나 빠진다.
  Future<Result<List<ParkingRecordDto>, DatabaseFailure>> newest(
    int count, {
    ParkingRecordDto? after,
  }) => _records(
    after == null ? '' : 'WHERE (parked_at_ms, return_id) < (?, ?)',
    [
      if (after != null) ...[after.parkedAtMs, after.returnId],
      count,
    ],
  );

  /// AI가 확인한 것만 읽는다.
  Future<Result<List<ParkingRecordDto>, DatabaseFailure>> newestScored(
    int count,
  ) => _records('WHERE broken IS NOT NULL', [count]);

  Future<Result<List<ParkingRecordDto>, DatabaseFailure>> _records(
    String where,
    List<Object?> values,
  ) async {
    final answer = await _database.read(
      'SELECT * FROM parkings $where $_newestFirst LIMIT ?',
      values,
    );
    switch (answer) {
      case Failed(:final failure):
        return Failed(failure);
      case Ok(value: final rows):
        try {
          return Ok([for (final row in rows) ParkingRecordDto.fromRow(row)]);
        } on FormatException catch (cause) {
          _database.log('read $file: ${cause.message}');
          return const Failed(DatabaseFailure());
        }
    }
  }

  Future<DatabaseFailure?> put(ParkingRecordDto record) => _database.write(
    'INSERT OR REPLACE INTO parkings '
    '(return_id, parked_at_ms, minutes, fare, broken) VALUES (?, ?, ?, ?, ?)',
    [
      record.returnId,
      record.parkedAtMs,
      record.minutes,
      record.fare,
      record.broken,
    ],
  );

  Future<DatabaseFailure?> correct(String returnId, String broken) =>
      _database.write('UPDATE parkings SET broken = ? WHERE return_id = ?', [
        broken,
        returnId,
      ]);

  Future<DatabaseFailure?> delete(String returnId) =>
      _database.write('DELETE FROM parkings WHERE return_id = ?', [returnId]);

  Future<DatabaseFailure?> putPhoto(String returnId, List<int> jpeg) async {
    if (jpeg.length > photoLimit) {
      _database.log('write $file: 사진이 너무 크다 ${jpeg.length}');
      return const DatabaseFailure();
    }
    return _database.write(
      'INSERT OR REPLACE INTO parking_photos (return_id, jpeg) VALUES (?, ?)',
      [returnId, Uint8List.fromList(jpeg)],
    );
  }

  Future<Result<List<int>?, DatabaseFailure>> photo(String returnId) async {
    final answer = await _database.read(
      'SELECT jpeg FROM parking_photos WHERE return_id = ?',
      [returnId],
    );
    return switch (answer) {
      Ok(value: [{'jpeg': final Uint8List jpeg}]) => Ok(jpeg),
      Ok() => const Ok(null),
      Failed(:final failure) => Failed(failure),
    };
  }
}
