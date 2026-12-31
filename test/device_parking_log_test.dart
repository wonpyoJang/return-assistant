@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/database_client.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/parking_log/domain/entity/parking_record.dart';
import 'package:return_assistant/features/parking_log/domain/value_object/parking_rule.dart';
import 'package:return_assistant/features/parking_log/infrastructure/device/device_parking_log.dart';
import 'package:return_assistant/features/parking_log/infrastructure/device/parking_log_client.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

ParkingRecord _record(String id, {int hour = 9, Set<ParkingRule>? broken}) =>
    ParkingRecord(
      returnId: id,
      parkedAt: DateTime.utc(2026, 12, 30, hour),
      minutes: 13,
      fare: 1750,
      broken: broken,
    );

void main() {
  late Directory folder;
  late List<String> lines;
  late DatabaseClient database;
  late DeviceParkingLog log;

  DatabaseClient open(
    String path, {
    List<String> versions = ParkingLogClient.versions,
  }) {
    final client = DatabaseClient(
      path,
      versions: versions,
      factory: databaseFactoryFfiNoIsolate,
      log: lines.add,
    );
    addTearDown(client.close);
    return client;
  }

  setUpAll(sqfliteFfiInit);
  setUp(() {
    folder = Directory.systemTemp.createTempSync('parking_log');
    addTearDown(() => folder.deleteSync(recursive: true));
    lines = [];
    database = open('${folder.path}/log.db');
    log = DeviceParkingLog(ParkingLogClient(database));
  });

  test('앱을 다시 켜도 새것부터 그대로 꺼낸다', () async {
    final old = _record('a', broken: {ParkingRule.road, ParkingRule.upright});
    final fine = _record('b', hour: 10, broken: {});
    final unknown = _record('c', hour: 11);
    for (final record in [old, unknown, fine]) {
      expect(await log.save(record), isTrue);
    }
    await database.close();
    final again = DeviceParkingLog(
      ParkingLogClient(open('${folder.path}/log.db')),
    );
    expect((await again.load(20))!.records, [unknown, fine, old]);
    expect(lines, isEmpty);
  });

  test('같은 번호는 한 줄이고, 늦은 답은 그 줄만 고친다', () async {
    await log.save(_record('a'));
    await log.save(_record('a'));
    await log.save(_record('b', hour: 10));
    await log.correct('a', {ParkingRule.crosswalk});
    final records = (await log.load(20))!.records;
    expect(records.map((r) => (r.returnId, r.score)), [('b', null), ('a', 70)]);
  });

  test('부른 차례대로 끝나 기다리지 않아도 늦은 답이 남는다', () async {
    await (log.save(_record('a')), log.correct('a', {})).wait;
    expect((await log.load(20))!.find('a')!.score, 100);
  });

  test('지운 기록은 늦은 답이 와도 되살아나지 않는다', () async {
    await log.save(_record('a'));
    await log.remove('a');
    await log.correct('a', {});
    expect((await log.load(20))!.records, isEmpty);
  });

  test('번호에 따옴표가 있어도 글자로만 다룬다', () async {
    const id = "a'); DROP TABLE parkings; --";
    await log.save(_record(id));
    await log.save(_record('b', hour: 10));
    await log.remove(id);
    expect((await log.load(20))!.records.single.returnId, 'b');
  });

  test('모르는 규칙이 적힌 기록은 점수를 높이지 않고 비운다', () async {
    await log.save(_record('a'));
    await database.write('UPDATE parkings SET broken = ?', ['road,newer']);
    expect((await log.load(20))!.records.single.score, isNull);
  });

  test('표의 모양이 바뀌면 남은 기록에 새 단계만 실행한다', () async {
    await log.save(_record('a'));
    await database.close();
    final newer = open(
      '${folder.path}/log.db',
      versions: [
        ...ParkingLogClient.versions,
        'ALTER TABLE parkings ADD COLUMN note TEXT',
      ],
    );
    final rows = await newer.read('SELECT return_id, note FROM parkings');
    expect((rows as Ok<List<DatabaseRow>, DatabaseFailure>).value, [
      {'return_id': 'a', 'note': null},
    ]);
  });

  File shot(List<int> bytes) =>
      File('${folder.path}/shot.jpg')..writeAsBytesSync(bytes);

  test('사진은 카메라의 파일이 사라져도 남고, 기록과 함께 지워진다', () async {
    final file = shot([1, 2, 3]);
    expect(await log.keepPhoto('a', file.path), isTrue);
    file.deleteSync();
    await log.save(_record('a'));
    await log.save(_record('b'));
    // 같은 기록을 다시 적거나 고쳐도 사진은 그대로다.
    await log.save(_record('a'));
    await log.correct('a', {});
    expect(await log.photo('a'), [1, 2, 3]);
    expect(await log.photo('b'), isNull);

    await log.remove('a');
    expect(await log.photo('a'), isNull);
    final left = await database.read('SELECT return_id FROM parking_photos');
    expect((left as Ok<List<DatabaseRow>, DatabaseFailure>).value, isEmpty);
  });

  test('파일이 없거나 너무 큰 사진은 남기지 않고, 기록은 그대로 남는다', () async {
    expect(await log.keepPhoto('a', '${folder.path}/none.jpg'), isFalse);
    final big = shot(List.filled(ParkingLogClient.photoLimit + 1, 0));
    expect(await log.keepPhoto('a', big.path), isFalse);
    await log.save(_record('a'));
    expect(await log.photo('a'), isNull);
    expect((await log.load(20))!.find('a'), isNotNull);
  });

  test('업데이트하기 전에 남은 기록에도 사진을 남길 수 있다', () async {
    final path = '${folder.path}/old.db';
    final old = open(path, versions: [ParkingLogClient.versions.first]);
    await DeviceParkingLog(ParkingLogClient(old)).save(_record('a'));
    await old.close();
    final now = DeviceParkingLog(ParkingLogClient(open(path)));
    expect(await now.keepPhoto('b', shot([1]).path), isTrue);
    expect(await now.photo('b'), [1]);
    expect((await now.load(20))!.records, [_record('a')]);
  });

  test('파일이 깨지면 던지지 않고, 내용 없이 로그만 남긴다', () async {
    final path = '${folder.path}/broken.db';
    File(path).writeAsStringSync('데이터베이스가 아닌 글' * 100);
    final broken = DeviceParkingLog(ParkingLogClient(open(path)));
    expect(await broken.save(_record('secret')), isFalse);
    expect(await broken.load(20), isNull);
    expect(lines, hasLength(2));
    expect(lines.join(), isNot(contains('secret')));
  });

  test('열지 못했다가 나아지면 다시 쓸 수 있다', () async {
    final path = '${folder.path}/later/log.db';
    File('${folder.path}/later').writeAsStringSync('');
    final later = DeviceParkingLog(ParkingLogClient(open(path)));
    expect(await later.save(_record('a')), isFalse);
    File('${folder.path}/later').deleteSync();
    expect(await later.save(_record('a')), isTrue);
  });
}
