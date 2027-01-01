import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/broken_part.dart';
import 'package:return_assistant/app/catch_errors.dart';
import 'package:return_assistant/core/error_log.dart';
import 'package:return_assistant/core/prefs_client.dart';

import 'memory_prefs.dart';

final _stack = StackTrace.fromString('header\n#0      pay (pay.dart:1:2)');

void main() {
  late MemoryPrefs memory;
  late ErrorLog log;

  ErrorLog open() => ErrorLog(PrefsClient(prefs: memory));

  setUp(() {
    memory = MemoryPrefs();
    log = open();
  });

  group('기록', () {
    test('시각, 온 곳, 종류, 스택을 남기고 오류의 글은 남기지 않는다', () async {
      final now = DateTime.utc(2027, 1, 1, 3);
      await withClock(
        Clock.fixed(now),
        () => log.add(StateError('주소 서울'), _stack, from: 'async'),
      );
      final [entry] = await open().read();
      expect(entry, {
        'at': '2027-01-01T03:00:00.000Z',
        'from': 'async',
        'type': 'StateError',
        'stack': '$_stack',
      });
    });

    test('앱을 켠 동안 같은 오류는 한 번만 남긴다', () async {
      await log.add(StateError('1'), _stack, from: 'ui');
      await log.add(StateError('2'), _stack, from: 'ui');
      expect(await log.read(), hasLength(1));
      await open().add(StateError('3'), _stack, from: 'ui');
      expect(await log.read(), hasLength(2));
    });

    test('한꺼번에 나도 차례로 남기고 오래된 것부터 버린다', () async {
      await Future.wait([
        for (var i = 0; i < ErrorLog.keep + 2; i++)
          log.add(StateError(''), StackTrace.fromString('#0 f$i'), from: 'ui'),
      ]);
      final entries = await log.read();
      expect(entries, hasLength(ErrorLog.keep));
      expect(entries.first['stack'], '#0 f2');
      expect(entries.last['stack'], '#0 f${ErrorLog.keep + 1}');
    });

    test('긴 스택은 앞만 남긴다', () async {
      final long = StackTrace.fromString('#0 ${'f' * ErrorLog.maxStack}');
      await log.add(StateError(''), long, from: 'ui');
      final [entry] = await log.read();
      expect(entry['stack'], hasLength(ErrorLog.maxStack));
    });

    test('저장소가 고장 나도 던지지 않는다', () async {
      memory.broken = true;
      await log.add(StateError(''), _stack, from: 'ui');
      expect(await log.read(), isEmpty);
    });
  });

  group('잡기', () {
    late FlutterExceptionHandler? onFlutter;
    late bool Function(Object, StackTrace)? onAsync;
    late FlutterExceptionHandler present;
    late ErrorWidgetBuilder broken;

    /// 시험 도구도 같은 자리를 쓰므로 끝나기 전에 돌려놓는다.
    void restore() {
      FlutterError.onError = onFlutter;
      PlatformDispatcher.instance.onError = onAsync;
      FlutterError.presentError = present;
      ErrorWidget.builder = broken;
    }

    void start() {
      // 시험의 가짜 시간 안에서 만들어야 기다릴 수 있다.
      log = open();
      onFlutter = FlutterError.onError;
      onAsync = PlatformDispatcher.instance.onError;
      present = FlutterError.presentError;
      broken = ErrorWidget.builder;
      FlutterError.presentError = (_) {};
      catchErrors(log, hideDetails: true);
    }

    testWidgets('그리다 난 오류는 그 자리만 바뀌고 나머지는 남는다', (tester) async {
      start();
      await tester.pumpWidget(
        MaterialApp(
          home: Column(
            children: [
              const Text('살아 있음'),
              Builder(builder: (_) => throw StateError('그리기')),
            ],
          ),
        ),
      );
      restore();
      expect(find.text('살아 있음'), findsOneWidget);
      expect(find.byType(BrokenPart), findsOneWidget);
      expect((await log.read()).single['from'], 'ui');
    });

    // 엔진이 이 자리를 부르는 것까지는 시험 도구가 가로채 볼 수 없다.
    test('아무도 잡지 않은 비동기 오류를 받고 처리했다고 답한다', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      start();
      final handled = PlatformDispatcher.instance.onError!(
        StateError('비동기'),
        _stack,
      );
      restore();
      expect(handled, isTrue);
      expect((await log.read()).single['from'], 'async');
    });

    test('Riverpod이 잡은 오류도 잡지 않은 비동기 오류로 온다', () async {
      final seen = <Object>[];
      await runZonedGuarded(() async {
        final app = ProviderContainer();
        final bad = Provider<int>((_) => throw StateError('provider'));
        final up = NotifierProvider<_Up, int>(_Up.new);
        app.listen(up, (_, _) => throw StateError('listen'));
        app.read(up.notifier).add();
        await Future<void>.delayed(Duration.zero);
        expect(() => app.read(bad), throwsA(anything));
        app.dispose();
      }, (error, _) => seen.add(error));
      expect(seen.whereType<StateError>().map((e) => e.message), ['listen']);
    });
  });

  for (final size in const [Size(40, 20), Size(320, 600)]) {
    testWidgets('깨진 자리의 안내는 $size를 넘치지 않고 채운다', (tester) async {
      await tester.pumpWidget(
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints.loose(size),
            child: const BrokenPart(),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(BrokenPart)), size);
      expect(find.byType(Text), findsOneWidget);
    });
  }
}

class _Up extends Notifier<int> {
  @override
  int build() => 0;
  void add() => state++;
}
