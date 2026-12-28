import 'dart:async';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/data/phone_notice.dart';
import 'package:return_assistant/domain/parking_judge.dart';
import 'package:return_assistant/l10n/labels.dart';

AppLocalizations _korean() => lookupAppLocalizations(const Locale('ko'));

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('return_assistant/late_notice');
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('문제가 있을 때만 알림 글을 넘긴다', () async {
    final calls = <Object?>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add([call.method, call.arguments]);
      return null;
    });
    PhoneNotice(_korean)
      ..waitFor('a')
      ..finish('a')
      ..finish('b', issue: ParkingIssue.fallen);
    await pumpEventQueue();
    expect(calls, [
      [
        'waitFor',
        {'id': 'a'},
      ],
      [
        'finish',
        {'id': 'a'},
      ],
      [
        'finish',
        {
          'id': 'b',
          'title': '쓰러져 있어요',
          'body': '아직 근처라면 똑바로 세워 주세요. 요금은 더 늘지 않아요.',
        },
      ],
    ]);
  });

  for (final (name, answers) in [
    ('허락하면 이어서 알린다', true),
    ('답이 없으면 그만둔다', false),
  ]) {
    testWidgets('알림 허락을 묻는 동안 답이 오면 기다렸다가, $name', (tester) async {
      final permission = Completer<Object?>();
      final finished = <Object?>[];
      var asked = false;
      messenger.setMockMethodCallHandler(channel, (call) {
        if (call.method == 'askPermission') {
          asked = true;
          return permission.future;
        }
        finished.add((call.arguments as Map)['title']);
        return null;
      });
      PhoneNotice(_korean)
        ..prepare()
        ..finish('a', issue: ParkingIssue.fallen);
      await tester.pump(const Duration(seconds: 1));
      expect(asked, isFalse, reason: '까닭을 읽을 틈을 준다');
      await tester.pump(const Duration(seconds: 8));
      expect(asked, isTrue);
      expect(finished, isEmpty);
      if (answers) permission.complete(true);
      await tester.pump(const Duration(seconds: 2));
      expect(finished, [if (answers) '쓰러져 있어요' else null]);
    });
  }

  for (final problem in [
    MissingPluginException(),
    PlatformException(code: '고장'),
  ]) {
    testWidgets('알림이 ${problem.runtimeType}이어도 오류가 새지 않는다', (tester) async {
      messenger.setMockMethodCallHandler(channel, (_) => throw problem);
      PhoneNotice(_korean)
        ..prepare()
        ..finish('a', issue: ParkingIssue.road);
      await tester.pump(const Duration(seconds: 3));
    });
  }
}
