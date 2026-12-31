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
import 'package:return_assistant/features/parking_log/ui/parking_record_view.dart';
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

  group('기록 하나에서', () {
    /// 요금이 기록마다 달라 어느 기록인지 알 수 있다.
    ParkingRecord numbered(int number) => ParkingRecord(
      returnId: 'r$number',
      parkedAt: DateTime.utc(2026).add(Duration(hours: number)),
      minutes: number,
      fare: 1750,
      broken: const {},
    );
    List<ParkingRecord> records(int count) => [
      for (var i = count; i > 0; i--) numbered(i),
    ];
    Finder shown(int number) => find.textContaining('$number분 이용');

    Future<void> open(
      WidgetTester tester,
      MemoryParkingLog log,
      int number, {
      VoidCallback? onClose,
      bool still = false,
    }) async {
      final page = ParkingRecordView('r$number', onClose: onClose ?? () {});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [parkingLogRepositoryProvider.overrideWithValue(log)],
          child: app(
            Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: still),
                child: page,
              ),
            ),
            locale: const Locale('ko'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(shown(number), findsOneWidget);
    }

    Future<void> swipe(WidgetTester tester, double dx) async {
      await tester.fling(find.byType(PageView), Offset(dx, 0), 1000);
      await tester.pumpAndSettle();
    }

    testWidgets('왼쪽으로 밀면 더 오래된 기록, 오른쪽으로 밀면 더 최근 기록이다', (tester) async {
      await open(tester, MemoryParkingLog(records(3)), 2);
      await swipe(tester, -300);
      expect(shown(1), findsOneWidget);
      await swipe(tester, -300);
      expect(shown(1), findsOneWidget, reason: '마지막 기록이다');
      await swipe(tester, 300);
      await swipe(tester, 300);
      expect(shown(3), findsOneWidget);
      await swipe(tester, 300);
      expect(shown(3), findsOneWidget, reason: '가장 최근 기록이다');
    });

    for (final still in [false, true]) {
      testWidgets('밀지 않고 버튼으로도 넘긴다 (동작 줄이기 $still)', (tester) async {
        await open(tester, MemoryParkingLog(records(2)), 2, still: still);
        IconButton button(String name) => tester.widget(
          find.ancestor(
            of: find.byTooltip(name),
            matching: find.byType(IconButton),
          ),
        );
        expect(button('더 최근 기록').onPressed, isNull);
        await tester.tap(find.byTooltip('더 오래된 기록'));
        await tester.pump();
        if (still) expect(shown(1), findsOneWidget);
        await tester.pumpAndSettle();
        expect(shown(1), findsOneWidget);
        expect(button('더 오래된 기록').onPressed, isNull);
      });
    }

    testWidgets(
      '아이폰에서 왼쪽 가장자리를 밀면 기록을 넘기지 않고 목록으로 돌아간다',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              parkingLogRepositoryProvider.overrideWithValue(
                MemoryParkingLog(records(3)),
              ),
            ],
            child: app(
              Builder(
                builder: (context) => TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        body: ParkingRecordView('r2', onClose: () {}),
                      ),
                    ),
                  ),
                  child: const Text('목록'),
                ),
              ),
              locale: const Locale('ko'),
            ),
          ),
        );
        await tester.tap(find.text('목록'));
        await tester.pumpAndSettle();
        expect(shown(2), findsOneWidget);
        await tester.flingFrom(const Offset(5, 300), const Offset(400, 0), 900);
        await tester.pumpAndSettle();
        expect(find.byType(ParkingRecordView), findsNothing);
        expect(find.text('목록'), findsOneWidget);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets('기록이 하나뿐이면 넘기는 버튼이 없다', (tester) async {
      await open(tester, MemoryParkingLog(records(1)), 1);
      expect(find.byTooltip('더 오래된 기록'), findsNothing);
    });

    testWidgets('읽은 기록의 끝에서 밀면 이어 읽은 기록이 나온다', (tester) async {
      await open(tester, MemoryParkingLog(records(50)), 31);
      await swipe(tester, -300);
      expect(shown(30), findsOneWidget);
      await swipe(tester, -300);
      expect(shown(29), findsOneWidget);
    });

    testWidgets('이어 읽지 못하면 알리고, 다시 읽으면 이어진다', (tester) async {
      final log = _Slow(records(50))..broken = true;
      await open(tester, log, 31);
      await swipe(tester, -300);
      expect(find.text('다시 읽기'), findsOneWidget);
      log.broken = false;
      await tester.tap(find.text('다시 읽기'));
      await tester.pumpAndSettle();
      expect(shown(30), findsOneWidget);
    });

    testWidgets('넘긴 뒤에 지우면 처음 연 것이 아니라 보고 있는 기록이 지워진다', (tester) async {
      final log = MemoryParkingLog(records(3));
      var closed = 0;
      await open(tester, log, 3, onClose: () => closed++);
      await swipe(tester, -300);
      await tester.tap(find.text('기록 지우기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('지우기'));
      await tester.pumpAndSettle();
      final left = (await log.load(20))!.records.map((it) => it.returnId);
      expect(left, ['r3', 'r1']);
      expect(closed, 1);
      expect(shown(2), findsOneWidget, reason: '닫히는 동안 다른 기록이 보이지 않는다');
    });
  });
}
