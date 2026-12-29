import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/bike_check/application/bike_check_parts.dart';
import 'package:return_assistant/features/bike_check/domain/entity/bike.dart';
import 'package:return_assistant/features/bike_check/domain/interface/port/bike_server.dart';
import 'package:return_assistant/features/bike_check/domain/value_object/bike_number.dart';
import 'package:return_assistant/features/bike_check/ui/bike_check_view.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

import 'screens.dart';

typedef _Found = Result<Bike?, Failure>;

final _number = BikeNumber.tryParse('A1234')!;
final _bike = Bike(_number, batteryPercent: 90, farePerMinute: 250);
final _answers = <_Found?>[
  null,
  Ok(_bike),
  const Ok(null),
  const Failed(Failure.unreachable),
];

/// 답을 줄 때까지 붙들어 둔다. [ready]가 있으면 바로 답한다.
class _Server implements BikeServer {
  _Server([this.ready]);
  final _Found? ready;
  final asked = <BikeNumber>[];
  var reply = Completer<_Found>();

  @override
  Future<_Found> find(BikeNumber number) {
    asked.add(number);
    reply = Completer();
    if (ready case final ready?) reply.complete(ready);
    return reply.future;
  }
}

Widget _view(
  BikeServer server, {
  bool wrongNumber = false,
  VoidCallback? onRide,
  VoidCallback? onClose,
}) => ProviderScope(
  key: ObjectKey(server),
  overrides: [bikeServerProvider.overrideWithValue(server)],
  child: BikeCheckView(
    number: wrongNumber ? null : _number,
    onRide: onRide ?? () {},
    onClose: onClose ?? () {},
  ),
);

void main() {
  const korean = Locale('ko');

  Future<void> show(WidgetTester tester, Widget view) async {
    await tester.pumpWidget(app(view, locale: korean));
    await tester.pump();
  }

  testWidgets('탈 수 있으면 번호를 보이고, 눌러야만 대여를 시작한다', (tester) async {
    final server = _Server();
    var rides = 0;
    await show(tester, _view(server, onRide: () => rides++));
    expect(find.text('자전거를 확인하고 있어요'), findsOneWidget);
    expect(find.text('이 자전거 타기'), findsNothing);
    server.reply.complete(Ok(_bike));
    await tester.pump();
    for (final text in ['A1234', '90%', '250원/분']) {
      expect(find.text(text), findsOneWidget);
    }
    expect(rides, 0);
    await tester.tap(find.text('이 자전거 타기'));
    expect(rides, 1);
    expect(server.asked, [_number]);
  });

  testWidgets('탈 수 없으면 다른 자전거를 찾게 하고 타기 버튼을 두지 않는다', (tester) async {
    var closed = 0;
    await show(tester, _view(_Server(const Ok(null)), onClose: () => closed++));
    expect(find.textContaining('탈 수 없는'), findsOneWidget);
    expect(find.text('이 자전거 타기'), findsNothing);
    await tester.tap(find.text('확인'));
    expect(closed, 1);
  });

  testWidgets('번호가 아닌 링크는 서버에 묻지 않는다', (tester) async {
    final server = _Server();
    await show(tester, _view(server, wrongNumber: true));
    expect(find.textContaining('탈 수 없는'), findsOneWidget);
    expect(server.asked, isEmpty);
  });

  testWidgets('확인하지 못하면 다시 묻고, 묻는 동안에는 또 누를 수 없다', (tester) async {
    final server = _Server();
    await show(tester, _view(server));
    server.reply.complete(const Failed(Failure.unreachable));
    await tester.pump();
    expect(find.textContaining('요금은 시작되지 않았어요'), findsOneWidget);
    await tester.tap(find.text('다시 확인하기'));
    await tester.pump();
    expect(find.text('다시 확인하기'), findsNothing);
    server.reply.complete(Ok(_bike));
    await tester.pump();
    expect(find.text('이 자전거 타기'), findsOneWidget);
    expect(server.asked, hasLength(2));
  });

  testWidgets('닫았다가 같은 자전거를 열면 다시 묻는다', (tester) async {
    final server = _Server(Ok(_bike));
    final container = ProviderContainer.test(
      overrides: [bikeServerProvider.overrideWithValue(server)],
    );
    for (final open in [true, false, true]) {
      await show(
        tester,
        UncontrolledProviderScope(
          container: container,
          child: open
              ? BikeCheckView(number: _number, onRide: () {}, onClose: () {})
              : const SizedBox(),
        ),
      );
    }
    expect(server.asked, hasLength(2));
  });

  for (final locale in AppLocalizations.supportedLocales) {
    for (final scale in [1.0, 1.6, 3.1]) {
      testWidgets('$locale: 좁은 화면에서 글자가 $scale배여도 넘치지 않는다', (tester) async {
        tester.view
          ..physicalSize = const Size(320, 568)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        for (final answer in _answers) {
          await tester.pumpWidget(
            app(_view(_Server(answer)), locale: locale, textScale: scale),
          );
          await tester.pump();
          expect(tester.takeException(), isNull, reason: '$answer');
        }
      });
    }
  }

  testWidgets('누를 곳이 충분히 크고 이름이 있으며, 바뀐 화면을 읽는다', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final answer in _answers) {
      await show(tester, _view(_Server(answer)));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      final live = find.semantics.byPredicate(
        (node) => node.flagsCollection.isLiveRegion,
      );
      expect(live, findsOne, reason: '$answer');
    }
    semantics.dispose();
  });

  for (final brightness in Brightness.values) {
    testWidgets('${brightness.name}: 글자와 배경의 대비가 충분하다', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final answer in _answers) {
        await tester.pumpWidget(
          app(_view(_Server(answer)), brightness: brightness),
        );
        await tester.pump(const Duration(seconds: 1));
        await expectLater(
          tester,
          meetsGuideline(textContrastGuideline),
          reason: '$answer',
        );
      }
      semantics.dispose();
      // Flutter 3.44의 대비 검사는 웹에서 이미 버린 그림을 읽어 실패한다.
    }, skip: kIsWeb);
  }
}
