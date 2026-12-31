import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/parking_log/application/parking_log_parts.dart';
import 'package:return_assistant/features/parking_log/application/state/latest_parking_notifier.dart';
import 'package:return_assistant/features/parking_log/domain/entity/parking_log.dart';
import 'package:return_assistant/features/parking_log/domain/entity/parking_record.dart';
import 'package:return_assistant/features/parking_log/domain/value_object/parking_rule.dart';
import 'package:return_assistant/features/parking_log/infrastructure/fake/memory_parking_log.dart';
import 'package:return_assistant/features/parking_log/ui/labels.dart';
import 'package:return_assistant/features/parking_log/ui/parking_history_view.dart';
import 'package:return_assistant/features/parking_log/ui/parking_record_view.dart';
import 'package:return_assistant/features/parking_log/ui/parking_score_bar.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';

import 'demo.dart';
import 'screens.dart';

final _now = DateTime(2026, 12, 30, 13, 30);

ParkingRecord _record(String id, DateTime at, [Set<ParkingRule>? broken]) =>
    ParkingRecord(
      returnId: id,
      parkedAt: at.toUtc(),
      minutes: 13,
      fare: 1750,
      broken: broken,
    );

final _records = [
  _record('today', DateTime(2026, 12, 30, 13, 5), {}),
  _record('yesterday', DateTime(2026, 12, 29, 23, 59)),
  _record('road', DateTime(2026, 12, 26, 18, 12), {ParkingRule.road}),
  _record('all', DateTime(2025, 12, 31, 8), {...ParkingRule.values}),
];

/// 저장소가 고장 난 휴대폰.
class _Broken extends MemoryParkingLog {
  _Broken([super.records]);
  bool readable = false;

  @override
  Future<ParkingLog?> load(int count) async =>
      readable ? super.load(count) : null;

  @override
  Future<bool> remove(String returnId) async => false;
}

class _Latest extends LatestParkingNotifier {
  _Latest(this._id);
  final String? _id;

  @override
  String? build() => _id;
}

Widget _with(Widget child, {MemoryParkingLog? log, String? latest = 'today'}) =>
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        parkingLogRepositoryProvider.overrideWithValue(
          log ?? MemoryParkingLog(_records),
        ),
        latestParkingProvider.overrideWith(() => _Latest(latest)),
      ],
      child: child,
    );

Widget _bar({required bool waiting}) =>
    ParkingScoreBar(waiting: waiting, onOpen: () {});

Widget _detail(String id) => ParkingRecordView(id, onClose: () {});

Widget _history() => ParkingHistoryView(onOpen: (_) {}, onClose: () {});

void main() {
  const ko = Locale('ko');

  Future<void> show(WidgetTester tester, Widget screen) =>
      withClock(Clock.fixed(_now), () async {
        await tester.pumpWidget(app(screen, locale: ko));
        await tester.pump();
      });

  /// 화면과 상태를 차례로 보인다.
  Future<void> everyScreen(
    WidgetTester tester,
    Widget Function(Widget screen) wrap,
    Future<void> Function(String name) check,
  ) async {
    final screens = {
      '완료': _with(view(const Returned(discounted), scoreBar: _bar)),
      '깎임': _with(
        view(const Returned(discounted), scoreBar: _bar),
        latest: 'all',
      ),
      '기다림': _with(view(waiting, scoreBar: _bar)),
      '목록': _with(_history()),
      '빈 목록': _with(_history(), log: MemoryParkingLog()),
      '점수 없는 목록': _with(_history(), log: MemoryParkingLog([_records[1]])),
      '읽지 못함': _with(_history(), log: _Broken()),
      for (final record in _records)
        record.returnId: _with(_detail(record.returnId)),
      '없는 기록': _with(_detail('none')),
    };
    for (final MapEntry(key: name, value: screen) in screens.entries) {
      await tester.pumpWidget(wrap(screen));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await check(name);
    }
    await tester.pumpWidget(wrap(_with(_detail('road'))));
    await tester.pump();
    final delete = find.byType(TextButton);
    await tester.ensureVisible(delete);
    await tester.tap(delete);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await check('지울지 묻기');
    await tester.pumpWidget(const SizedBox());
  }

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: 글자를 가장 크게 해도 넘치지 않는다', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await everyScreen(
        tester,
        (screen) => app(screen, locale: locale, textScale: 3.1),
        (name) async => expect(tester.takeException(), isNull, reason: name),
      );
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('${brightness.name}: 누를 곳이 크고 이름이 있고 글자가 또렷하다', (tester) async {
      final semantics = tester.ensureSemantics();
      await everyScreen(
        tester,
        (screen) => app(screen, brightness: brightness),
        (name) async {
          for (final rule in [
            iOSTapTargetGuideline,
            androidTapTargetGuideline,
            labeledTapTargetGuideline,
            // Flutter 3.44의 대비 검사는 웹에서 이미 버린 그림을 읽어 실패한다.
            if (!kIsWeb) textContrastGuideline,
          ]) {
            await expectLater(tester, meetsGuideline(rule), reason: name);
          }
        },
      );
      semantics.dispose();
    });
  }

  testWidgets('목록은 날짜와 지키지 못한 것을 글로 말한다', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    addTearDown(tester.view.reset);
    await show(tester, _with(_history()));
    for (final text in [
      '60점',
      '점수가 있는 최근 3번의 평균',
      '오늘 오후 1:05',
      '모두 잘 지켰어요',
      '어제 오후 11:59',
      'AI가 확인하지 못했어요',
      '점수 없음',
      '12월 26일 오후 6:12',
      '차도에 세웠어요',
      '2025년 12월 31일 오전 8:00',
      '점자블록을 막았어요 외 3가지',
      '0점',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('기록 하나는 규칙마다 받은 점수와 다음에 할 일을 말한다', (tester) async {
    await show(tester, _with(_detail('road')));
    for (final text in [
      '12월 26일 주차',
      '80점',
      '오후 6:12 · 13분 이용 · 1,750원',
      '40 / 40점',
      '0 / 20점',
      '아쉬워요',
      '차도 대신 보도 가장자리에 세워 주세요.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('확인하지 못한 기록은 규칙을 지켰다고도 어겼다고도 하지 않는다', (tester) async {
    await show(tester, _with(_detail('yesterday')));
    expect(find.text('점수 없음'), findsOneWidget);
    expect(find.text('잘 지켰어요'), findsNothing);
    expect(find.text('아쉬워요'), findsNothing);
  });

  testWidgets('이번 기록이 남지 않았으면 지난 점수를 이번 것으로 보이지 않는다', (tester) async {
    await show(tester, _with(_bar(waiting: false), latest: 'not-saved'));
    expect(find.textContaining('점'), findsNothing);
  });

  testWidgets('깎인 점수는 까닭을 함께 말한다', (tester) async {
    await show(tester, _with(_bar(waiting: false), latest: 'all'));
    expect(
      find.text('점자블록 -40점, 횡단보도 -30점, 차도 -20점, 쓰러짐 -10점'),
      findsOneWidget,
    );
    await show(tester, _with(_bar(waiting: false)));
    expect(find.textContaining('-'), findsNothing);
  });

  testWidgets('답을 기다리는 동안에는 점수가 없다고 단정하지 않는다', (tester) async {
    await show(tester, _with(_bar(waiting: true), latest: 'yesterday'));
    expect(find.text('확인 중'), findsOneWidget);
    expect(find.text('점수 없음'), findsNothing);
  });

  testWidgets('읽지 못하면 다시 읽을 수 있다', (tester) async {
    final log = _Broken(_records);
    await show(tester, _with(_history(), log: log));
    log.readable = true;
    await tester.tap(find.text('다시 읽기'));
    await tester.pump();
    await tester.pump();
    expect(find.text('60점'), findsOneWidget);
  });

  testWidgets('지우기는 한 번 묻고, 그대로 두면 남는다', (tester) async {
    final log = MemoryParkingLog(_records);
    var closed = 0;
    await show(
      tester,
      _with(ParkingRecordView('road', onClose: () => closed++), log: log),
    );
    await tester.tap(find.text('기록 지우기'));
    await tester.pump();
    await tester.tap(find.text('그대로 두기'));
    await tester.pump();
    expect((await log.load(20))!.find('road'), isNotNull);

    await tester.tap(find.text('기록 지우기'));
    await tester.pump();
    await tester.tap(find.text('지우기'));
    await tester.pump();
    await tester.pump();
    expect((await log.load(20))!.find('road'), isNull);
    expect(closed, 1);
  });

  testWidgets('지우지 못하면 닫지 않고 알린다', (tester) async {
    var closed = 0;
    final log = _Broken(_records)..readable = true;
    await show(
      tester,
      _with(ParkingRecordView('road', onClose: () => closed++), log: log),
    );
    await tester.tap(find.text('기록 지우기'));
    await tester.pump();
    await tester.tap(find.text('지우기'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('지우지 못했어요'), findsOneWidget);
    expect(closed, 0);
  });

  testWidgets('반납을 끝내고 점수를 눌러 기록을 보고 지운다', (tester) async {
    final demo = Demo();
    await demo.open(tester);
    await demo.tap(tester, '주행 종료하기');
    await tester.tap(find.byTooltip('안내 닫고 촬영하기'));
    await demo.settle(tester);
    await tester.tap(find.byTooltip('사진 찍기'));
    for (var i = 0; i < 4; i++) {
      await demo.settle(tester);
    }
    expect(find.text('100점'), findsNWidgets(2));
    await demo.tap(tester, '기록 보기');
    expect(find.text('주차 기록'), findsOneWidget);
    await demo.tap(tester, '모두 잘 지켰어요');
    expect(find.text('40 / 40점'), findsOneWidget);
    await demo.tap(tester, '기록 지우기');
    await demo.tap(tester, '지우기');
    expect(find.textContaining('아직 주차 기록이'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
