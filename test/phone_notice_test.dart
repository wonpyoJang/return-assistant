import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/data/phone_notice.dart';
import 'package:return_assistant/domain/parking_judge.dart';
import 'package:return_assistant/l10n/labels.dart';

final _l10n = lookupAppLocalizations(const Locale('ko'));
NoticeWords _korean(ParkingIssue issue) =>
    (title: _l10n.issueTitle(issue), body: _l10n.issueLate(issue));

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
          'body': '아직 근처라면 똑바로 세워 주세요.\n요금은 더 늘지 않아요.',
        },
      ],
    ]);
  });

  test('앱 안에는 문제가 있을 때만 띄운다', () {
    final notice = PhoneNotice(_korean)..finish('a');
    expect(notice.inApp.value, isNull);
    notice.finish('b', issue: ParkingIssue.road);
    expect(notice.inApp.value, ParkingIssue.road);
  });

  test('새 사진을 찍으면 앞 반납의 알림을 치운다', () {
    final notice = PhoneNotice(_korean)
      ..finish('a', issue: ParkingIssue.road)
      ..waitFor('b');
    expect(notice.inApp.value, isNull);
  });

  testWidgets('까닭을 읽을 틈을 준 뒤 허용을 묻는다', (tester) async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return null;
    });
    PhoneNotice(_korean).prepare();
    await tester.pump(const Duration(seconds: 1));
    expect(calls, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    expect(calls, ['askPermission']);
  });

  for (final problem in [
    MissingPluginException(),
    PlatformException(code: '고장'),
  ]) {
    testWidgets('알림이 ${problem.runtimeType}이어도 앱 안에는 띄운다', (tester) async {
      messenger.setMockMethodCallHandler(channel, (_) => throw problem);
      final notice = PhoneNotice(_korean)
        ..prepare()
        ..finish('a', issue: ParkingIssue.road);
      await tester.pump(const Duration(seconds: 3));
      expect(notice.inApp.value, ParkingIssue.road);
    });
  }
}
