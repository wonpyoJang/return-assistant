@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/connection/connection.dart';
import 'package:return_assistant/core/connection/phone_connection.dart';
import 'package:return_assistant/core/result.dart';
import 'package:riverpod/riverpod.dart';

const _name = 'return_assistant/connection';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = EventChannel(_name);
  late MockStreamHandlerEventSink phone;
  var isHeard = false;
  setUp(
    () => messenger.setMockStreamHandler(
      channel,
      MockStreamHandler.inline(
        onListen: (_, sink) {
          phone = sink;
          isHeard = true;
        },
        onCancel: (_) => isHeard = false,
      ),
    ),
  );
  tearDown(() => messenger.setMockStreamHandler(channel, null));

  ProviderContainer open() => ProviderContainer(
    overrides: [connectionProvider.overrideWithValue(const PhoneConnection())],
  );

  test('듣기 전에는 되는 것으로 보고, 바뀔 때마다 따른다', () async {
    final app = open();
    final seen = <bool>[];
    app.listen(
      isOnlineProvider,
      (_, now) => seen.add(now),
      fireImmediately: true,
    );
    await pumpEventQueue();
    phone
      ..success(true)
      ..success(false)
      ..success(false)
      ..error(code: 'broken')
      ..success(true);
    await pumpEventQueue();
    expect(seen, [true, false, true]);
    app.dispose();
    await pumpEventQueue();
    expect(isHeard, isFalse, reason: '듣지 않으면 휴대폰도 멈춘다');
  });

  test('답을 받지 못한 것만 돌아왔을 때 다시 묻는다', () async {
    final app = open();
    addTearDown(app.dispose);
    var asked = 0;
    final question = FutureProvider<Result<int, Failure>>(
      (ref) => ref.askUntilAnswered(
        () async =>
            ++asked == 1 ? const Failed(Failure.unreachable) : Ok(asked),
      ),
    );
    app.listen(question, (_, _) {});
    await pumpEventQueue();
    for (var i = 0; i < 2; i++) {
      phone
        ..success(false)
        ..success(true);
      await pumpEventQueue();
    }
    expect(asked, 2, reason: '받은 답은 버리지 않는다');
    expect(app.read(question).value, isA<Ok<int, Failure>>());
  });

  test('두 휴대폰의 코드가 같은 통로를 쓴다', () {
    for (final path in [
      'ios/Runner/Connection.swift',
      'android/app/src/main/kotlin/dev/sample/return_assistant/Connection.kt',
    ]) {
      expect(File(path).readAsStringSync(), contains('"$_name"'));
    }
  });
}
