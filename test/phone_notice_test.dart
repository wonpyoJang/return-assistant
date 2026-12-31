import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/device/phone_notice.dart';
import 'package:return_assistant/features/return/infrastructure/dto/notice_dto.dart';
import 'package:return_assistant/features/return/ui/labels.dart';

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

  test('기기가 없다는 답은 휴대폰 알림으로 부르지 않는다', () async {
    final calls = <Object?>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add([call.method, call.arguments]);
      return null;
    });
    PhoneNotice(_korean).finish('a', issue: ParkingIssue.noVehicle);
    await pumpEventQueue();
    expect(calls, [
      [
        'finish',
        {'id': 'a'},
      ],
    ]);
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

  test('푸시 주소를 휴대폰에 묻고, 받지 못했으면 없다고 한다', () async {
    String? address;
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'pushAddress' ? address : fail('$call'),
    );
    final phone = PhoneNotice(_korean);
    expect(await phone.pushAddress(), isNull);
    address = 'ab12';
    expect(await phone.pushAddress(), (device: 'ab12', os: PushOs.android));
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final onIphone = await phone.pushAddress();
    debugDefaultTargetPlatformOverride = null;
    expect(onIphone, (device: 'ab12', os: PushOs.ios));
  });

  for (final problem in [
    MissingPluginException(),
    PlatformException(code: '고장'),
  ]) {
    testWidgets('알림이 ${problem.runtimeType}이어도 오류를 던지지 않는다', (tester) async {
      messenger.setMockMethodCallHandler(channel, (_) => throw problem);
      PhoneNotice(_korean)
        ..prepare()
        ..finish('a', issue: ParkingIssue.road);
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    });
  }
}
