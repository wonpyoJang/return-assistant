@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/infrastructure/device/phone_connection.dart';

const _name = 'return_assistant/connection';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = EventChannel(_name);
  tearDown(() => messenger.setMockStreamHandler(channel, null));

  Future<int> restoredAfter(List<Object?> events) async {
    var isStopped = false;
    messenger.setMockStreamHandler(
      channel,
      MockStreamHandler.inline(
        onListen: (_, sink) {
          for (final event in events) {
            event is Exception
                ? sink.error(code: 'broken')
                : sink.success(event);
          }
        },
        onCancel: (_) => isStopped = true,
      ),
    );
    var times = 0;
    final hearing = const PhoneConnection().restored.listen((_) => times++);
    await pumpEventQueue();
    await hearing.cancel();
    await pumpEventQueue();
    expect(isStopped, isTrue, reason: '듣지 않으면 휴대폰도 멈춘다');
    return times;
  }

  for (final (name, events, times) in [
    ('처음부터 되면 돌아온 것이 아니다', [true, true], 0),
    ('끊겼다가 되면 한 번 알린다', [true, false, true, true], 1),
    ('처음부터 끊겼어도 되면 알린다', [false, true], 1),
    ('끊긴 채면 알리지 않는다', [true, false, false], 0),
    ('두 번 끊기면 두 번 알린다', [false, true, false, true], 2),
    ('고장이 섞여도 이어서 듣는다', [false, Exception(), true], 1),
  ]) {
    test(name, () async => expect(await restoredAfter(events), times));
  }

  test('두 휴대폰의 코드가 같은 통로를 쓴다', () {
    for (final path in [
      'ios/Runner/Connection.swift',
      'android/app/src/main/kotlin/dev/sample/return_assistant/Connection.kt',
    ]) {
      expect(File(path).readAsStringSync(), contains('"$_name"'));
    }
  });
}
