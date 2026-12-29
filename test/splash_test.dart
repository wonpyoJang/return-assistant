@TestOn('vm')
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:return_assistant/app/splash.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

import 'screens.dart';

class _Bundle extends CachingAssetBundle {
  _Bundle(this.file);
  final Future<ByteData> file;

  @override
  Future<ByteData> load(String key) => file;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SplashMotion motion;
  var taps = 0;
  setUpAll(() async => motion = (await SplashMotion.load())!);
  setUp(() => taps = 0);

  Future<void> open(
    WidgetTester tester, {
    bool wanted = true,
    bool hasMotion = true,
    bool reduceMotion = false,
    bool screenReader = false,
    Locale? locale,
    double textScale = 1,
  }) async {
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
        locale: locale,
        textScale: textScale,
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

  for (final (name, file) in <(String, Future<ByteData> Function())>[
    ('없으면', () => Future.error(FlutterError('없다'))),
    ('깨졌으면', () async => ByteData(3)),
    ('끝내 안 읽히면', () => Completer<ByteData>().future),
  ]) {
    testWidgets('파일이 $name 1초 안에 스플래시를 포기한다', (tester) async {
      var done = false;
      SplashMotion? loaded;
      unawaited(
        SplashMotion.load(bundle: _Bundle(file())).then((motion) {
          loaded = motion;
          done = true;
        }),
      );
      await tester.pump(const Duration(seconds: 1));
      expect((done, loaded), (true, null));
    });
  }

  testWidgets('그림의 가운데가 정한 높이에 있다', (tester) async {
    await open(tester);
    final screen = tester.getSize(find.byType(Splash));
    final picture = tester.getCenter(find.byType(Lottie));
    expect(picture.dx, screen.width / 2);
    expect(picture.dy, closeTo(screen.height * SplashMotion.height, 0.5));
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: 작은 화면에서 글자를 두 배로 키워도 넘치지 않는다', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await open(tester, locale: locale, textScale: 2);
      await tester.pump(const Duration(milliseconds: 500));
      final l10n = lookupAppLocalizations(locale);
      expect(tester.getRect(find.text(l10n.splashLine)).bottom, lessThan(568));
    });
  }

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
