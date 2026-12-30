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
  ];

  final DatabaseClient _database;

  Future<Result<List<ParkingRecordDto>, DatabaseFailure>> newest(
    int count,
  ) async {
    final answer = await _database.read(
      'SELECT * FROM parkings ORDER BY parked_at_ms DESC LIMIT ?',
      [count],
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
}
