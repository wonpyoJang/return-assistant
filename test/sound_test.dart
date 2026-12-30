@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/sound/phone_sound.dart';
import 'package:return_assistant/core/sound/sound.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';

import 'screens.dart';

class _Counting implements Sound {
  int praises = 0;

  @override
  void praise() => praises++;
}

void main() {
  Future<(StillReturn, _Counting)> open(
    WidgetTester tester,
    ReturnState first,
  ) async {
    final still = StillReturn(first);
    final sound = _Counting();
    await tester.pumpWidget(
      app(
        ProviderScope(
          overrides: [soundProvider.overrideWithValue(sound)],
          child: view(first, still: still),
        ),
      ),
    );
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    return (still, sound);
  }

  void lifecycle(WidgetTester tester, AppLifecycleState state) =>
      tester.binding.handleAppLifecycleStateChanged(state);

  testWidgets('칭찬할 때 한 번만 소리를 낸다', (tester) async {
    lifecycle(tester, AppLifecycleState.resumed);
    final (still, sound) = await open(tester, const Sending());
    still.show(waiting);
    await tester.pump();
    expect(sound.praises, 0);
    still.show(const Returned(receipt));
    await tester.pump();
    still.show(const Returned(discounted));
    await tester.pump();
    expect(sound.praises, 1);
  });

  testWidgets('칭찬이 아니면 소리를 내지 않는다', (tester) async {
    lifecycle(tester, AppLifecycleState.resumed);
    final (still, sound) = await open(tester, const Sending());
    still.show(const Returned(receipt, review: ReviewReason.unsure));
    await tester.pump();
    expect(sound.praises, 0);
  });

  testWidgets('앱을 내려 둔 사이에 온 칭찬은 소리로 부르지 않는다', (tester) async {
    lifecycle(tester, AppLifecycleState.resumed);
    final (still, sound) = await open(tester, waiting);
    lifecycle(tester, AppLifecycleState.inactive);
    still.show(const Returned(receipt));
    await tester.pump();
    expect(sound.praises, 0);
    lifecycle(tester, AppLifecycleState.resumed);
  });

  testWidgets('소리가 고장 나거나 없어도 오류를 내지 않는다', (tester) async {
    const channel = MethodChannel('return_assistant/sound');
    const PhoneSound().praise();
    await tester.pump();
    final messenger = tester.binding.defaultBinaryMessenger;
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    messenger.setMockMethodCallHandler(
      channel,
      (_) => throw PlatformException(code: 'broken'),
    );
    const PhoneSound().praise();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  test('두 휴대폰의 코드가 같은 통로로 같은 소리를 낸다', () {
    for (final path in [
      'ios/Runner/Sound.swift',
      'android/app/src/main/kotlin/dev/sample/return_assistant/Sound.kt',
    ]) {
      final code = File(path).readAsStringSync();
      expect(code, contains('"return_assistant/sound"'));
      expect(code, contains('"assets/return/sounds/praise.wav"'));
    }
    expect(File('assets/return/sounds/praise.wav').existsSync(), isTrue);
  });
}
