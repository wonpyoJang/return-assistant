@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/database_client.dart';
import 'package:return_assistant/features/parking_log/application/parking_log_parts.dart';
import 'package:return_assistant/features/parking_log/application/state/parking_log_notifier.dart';
import 'package:return_assistant/features/parking_log/domain/entity/parking_log.dart';
import 'package:return_assistant/features/parking_log/domain/entity/parking_record.dart';
import 'package:return_assistant/features/parking_log/domain/interface/repository/parking_log_repository.dart';
import 'package:return_assistant/features/parking_log/domain/value_object/parking_rule.dart';
import 'package:return_assistant/features/parking_log/infrastructure/device/device_parking_log.dart';
import 'package:return_assistant/features/parking_log/infrastructure/device/parking_log_client.dart';
import 'package:return_assistant/features/parking_log/infrastructure/fake/memory_parking_log.dart';
import 'package:return_assistant/features/parking_log/ui/parking_history_view.dart';
import 'package:return_assistant/features/parking_log/ui/parts/record_row.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'screens.dart';

/// 번호가 클수록 새 기록이다. 셋씩 같은 시각이다.
ParkingRecord _record(int number, {Set<ParkingRule>? broken = const {}}) =>
    ParkingRecord(
      returnId: 'r${number.toString().padLeft(3, '0')}',
      parkedAt: DateTime.utc(2026).add(Duration(hours: number ~/ 3)),
      minutes: 13,
      fare: 1750,
      broken: broken,
    );

List<ParkingRecord> _records(int count) => [
  for (var i = count - 1; i >= 0; i--) _record(i),
];

/// 다음 쪽을 읽지 못하거나 늦게 읽는 휴대폰.
class _Slow extends MemoryParkingLog {
  _Slow(super.records);
  bool broken = false;
  Completer<void>? wait;

  @override
  Future<ParkingLog?> more(ParkingLog log, int count) async {
    if (log.records.isEmpty) return super.more(log, count);
    final page = await super.more(log, count);
    await wait?.future;
    return broken ? null : page;
  }
}

void main() {
  setUpAll(sqfliteFfiInit);

  ParkingLogRepository device() {
    final folder = Directory.systemTemp.createTempSync('parking_pages');
    final database = DatabaseClient(
      '${folder.path}/log.db',
      versions: ParkingLogClient.versions,
      factory: databaseFactoryFfiNoIsolate,
    );
    addTearDown(() async {
      await database.close();
      folder.deleteSync(recursive: true);
    });
    return DeviceParkingLog(ParkingLogClient(database));
  }

  for (final (name, open) in [
    ('휴대폰', device),
    ('웹 데모', MemoryParkingLog.new),
  ]) {
    group(name, () {
      late ParkingLogRepository log;
      setUp(() => log = open());

      Future<void> fill(Iterable<ParkingRecord> records) async {
        for (final record in records) {
          await log.save(record);
        }
      }

      test('시각이 같은 기록이 쪽 사이에 걸려도 겹치거나 빠지지 않는다', () async {
        await fill(_records(50));
        var read = (await log.load(20))!;
        expect((read.records.length, read.hasMore), (20, true));
        read = (await log.more(read, 20))!;
        expect((read.records.length, read.hasMore), (40, true));
        read = (await log.more(read, 20))!;
        expect(read.records, _records(50));
        expect(read.hasMore, isFalse);
      });

      test('딱 한 쪽이면 더 있다고 하지 않는다', () async {
        await fill(_records(20));
        expect((await log.load(20))!.hasMore, isFalse);
      });

      test('읽는 사이 새 기록이 생기거나 지워져도 이어진다', () async {
        await fill(_records(50));
        final first = (await log.load(20))!;
        await log.save(_record(99));
        await log.remove('r040');
        final read = (await log.more(first, 20))!;
        expect(read.records, _records(50).take(40));
      });

      test('내 점수는 첫 쪽에 없는 것까지, 점수가 있는 최근 열 번이다', () async {
        await fill([
          for (var i = 40; i < 70; i++) _record(i, broken: null),
          _record(39, broken: {ParkingRule.road}),
          for (var i = 30; i < 39; i++) _record(i),
          _record(29, broken: {...ParkingRule.values}),
        ]);
        final read = (await log.load(20))!;
        expect(read.records.every((r) => r.score == null), isTrue);
        expect(read.averagedScores, [80, for (var i = 0; i < 9; i++) 100]);
        expect(read.myScore, 98);
      });
    });
  }

  ProviderContainer container(MemoryParkingLog log) => ProviderContainer.test(
    overrides: [parkingLogRepositoryProvider.overrideWithValue(log)],
  );

  test('더 읽는 사이 기록을 지우면 지운 것이 되살아나지 않는다', () async {
    final log = _Slow(_records(50))..wait = Completer();
    final app = container(log);
    await app.read(parkingLogProvider.future);
    final notifier = app.read(parkingLogProvider.notifier);
    final reading = notifier.more();
    await pumpEventQueue();
    await notifier.remove('r049');
    log.wait!.complete();
    expect(await reading, isTrue);
    final read = app.read(parkingLogProvider).value!;
    expect(read.records, _records(49).take(40));
  });

  test('지운 뒤에도 펼쳐 둔 만큼 남는다', () async {
    final app = container(MemoryParkingLog(_records(50)));
    await app.read(parkingLogProvider.future);
    final notifier = app.read(parkingLogProvider.notifier);
    await notifier.more();
    await notifier.remove('r049');
    expect(app.read(parkingLogProvider).value!.records, hasLength(40));
  });

  Future<ProviderContainer> show(
    WidgetTester tester,
    MemoryParkingLog log,
  ) async {
    final container = ProviderContainer.test(
      overrides: [parkingLogRepositoryProvider.overrideWithValue(log)],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: app(
          ParkingHistoryView(onOpen: (_) {}, onClose: () {}),
          locale: const Locale('ko'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    return container;
  }

  int read(ProviderContainer app) =>
      app.read(parkingLogProvider).value!.records.length;

  testWidgets('끝에 가까워질 때만 다음 쪽을 읽고 마지막 기록까지 간다', (tester) async {
    final app = await show(tester, MemoryParkingLog(_records(50)));
    expect(read(app), 20);
    for (var i = 0; i < 20; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
    }
    expect(read(app), 50);
    final last = tester.widget<RecordRow>(find.byType(RecordRow).last);
    expect(last.record.returnId, 'r000');
  });

  testWidgets('화면이 한 쪽보다 길면 채울 때까지 읽는다', (tester) async {
    tester.view.physicalSize = const Size(3000, 9000);
    addTearDown(tester.view.reset);
    final app = await show(tester, MemoryParkingLog(_records(60)));
    await tester.pumpAndSettle();
    expect(read(app), greaterThan(20));
  });

  testWidgets('다음 쪽을 읽지 못하면 읽은 것은 두고 다시 읽게 한다', (tester) async {
    final log = _Slow(_records(30))..broken = true;
    final app = await show(tester, log);
    await tester.scrollUntilVisible(find.text('다시 읽기'), 300);
    expect(read(app), 20);
    log.broken = false;
    await tester.ensureVisible(find.text('다시 읽기'));
    await tester.pump();
    await tester.tap(find.text('다시 읽기'));
    await tester.pumpAndSettle();
    expect(read(app), 30);
    expect(find.text('다시 읽기'), findsNothing);
  });
}
