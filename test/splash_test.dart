import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/splash.dart';

import 'screens.dart';

void main() {
  late SplashMotion motion;
  var taps = 0;
  setUp(() => taps = 0);

  Future<void> open(
    WidgetTester tester, {
    bool wanted = true,
    bool hasMotion = true,
    bool reduceMotion = false,
    bool screenReader = false,
  }) async {
    if (hasMotion) {
      motion = (await tester.runAsync<SplashMotion?>(SplashMotion.load))!;
    }
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: reduceMotion,
              accessibleNavigation: screenReader,
            ),
            child: Splash(
              motion: hasMotion ? motion : null,
              wanted: wanted,
              child: Center(
                child: TextButton(
                  onPressed: () => taps++,
                  child: const Text('주행'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tapRide(WidgetTester tester) async {
    await tester.tap(find.text('주행'), warnIfMissed: false);
    await tester.pump();
  }

  testWidgets('스플래시가 끝나면 앱을 쓸 수 있다', (tester) async {
    await open(tester);
    await tester.pump(motion.play);
    expect(taps, 0);
    await tester.pump(SplashMotion.fade);
    await tester.pump();
    await tapRide(tester);
    expect(taps, 1);
  });

  testWidgets('다 합쳐 1.5초를 넘지 않는다', (tester) async {
    await open(tester);
    expect(
      motion.play + SplashMotion.fade,
      lessThan(const Duration(milliseconds: 1500)),
    );
  });

  testWidgets('누르면 기다리지 않고 바로 걷힌다', (tester) async {
    await open(tester);
    await tester.pump(const Duration(milliseconds: 100));
    await tapRide(tester);
    expect(taps, 0, reason: '보이지 않는 버튼이 눌리면 안 된다');
    await tester.pump(SplashMotion.fade);
    await tester.pump();
    await tapRide(tester);
    expect(taps, 1);
  });

  testWidgets('보이는 도중에 하던 반납을 찾으면 바로 비킨다', (tester) async {
    await open(tester);
    await tester.pump(const Duration(milliseconds: 100));
    await open(tester, wanted: false);
    await tester.pump();
    await tapRide(tester);
    expect(taps, 1);
  });

  for (final (name, show) in <(String, Future<void> Function(WidgetTester))>[
    ('하던 반납이 있으면', (t) => open(t, wanted: false)),
    ('동작 줄이기를 켰으면', (t) => open(t, reduceMotion: true)),
    ('화면 읽기를 쓰면', (t) => open(t, screenReader: true)),
    ('파일을 못 읽었으면', (t) => open(t, hasMotion: false)),
  ]) {
    testWidgets('$name 덮지 않는다', (tester) async {
      await show(tester);
      await tapRide(tester);
      expect(taps, 1);
    });
  }
}
