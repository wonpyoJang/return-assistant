@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:return_assistant/app/splash.dart';
import 'package:return_assistant/core/theme.dart';

const _assets = 'ios/Runner/Assets.xcassets';

Future<Uint8List> _pixels(ui.Image image) async =>
    (await image.toByteData())!.buffer.asUint8List();

/// 아이폰이 앱을 켜는 동안 보이는 그림과 로티가 끊김 없이 이어지는지 본다.
/// 로티를 고쳤으면 `flutter test --update-goldens test/launch_image_test.dart`로
/// 아이폰 그림을 다시 만든다.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (scale, suffix) in [(1, ''), (2, '@2x'), (3, '@3x')]) {
    test('아이폰 첫 그림 $scale배가 로티의 첫 장면과 같다', () async {
      final json = File('assets/app/motion/splash.json').readAsBytesSync();
      final motion = LottieDrawable(await LottieComposition.fromBytes(json))
        ..setProgress(0);
      final side = SplashMotion.size * scale;
      final recorder = ui.PictureRecorder();
      motion.draw(Canvas(recorder), Rect.fromLTWH(0, 0, side, side));
      final first = await recorder.endRecording().toImage(
        side.toInt(),
        side.toInt(),
      );

      final file = File('$_assets/LaunchImage.imageset/LaunchImage$suffix.png');
      if (autoUpdateGoldenFiles) {
        final png = await first.toByteData(format: ui.ImageByteFormat.png);
        file.writeAsBytesSync(png!.buffer.asUint8List());
      }
      final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
      final launch = (await codec.getNextFrame()).image;
      expect((launch.width, launch.height), (first.width, first.height));

      final a = await _pixels(first);
      final b = await _pixels(launch);
      var difference = 0;
      for (var i = 0; i < a.length; i++) {
        difference += (a[i] - b[i]).abs();
      }
      // 운영체제마다 가장자리를 조금 다르게 칠한다.
      expect(difference / a.length, lessThan(0.5));
      expect(a.any((value) => value != 0), isTrue);
    });
  }

  test('아이폰 첫 그림의 높이가 로티와 같다', () {
    final screen = File(
      'ios/Runner/Base.lproj/LaunchScreen.storyboard',
    ).readAsStringSync();
    final ratio = RegExp(
      'firstAttribute="centerY".*multiplier="([0-9.]+)"',
    ).firstMatch(screen)!.group(1)!;
    expect(double.parse(ratio) / 2, closeTo(SplashMotion.height, 0.001));
  });

  test('아이폰 첫 화면의 바탕이 앱의 바탕과 같다', () {
    final set =
        jsonDecode(
              File(
                '$_assets/LaunchBackground.colorset/Contents.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final colors = (set['colors'] as List).cast<Map<String, dynamic>>();
    Color read(Map<String, dynamic> entry) {
      final parts = (entry['color'] as Map)['components'] as Map;
      int part(String name) => int.parse(parts[name] as String);
      return Color.fromARGB(255, part('red'), part('green'), part('blue'));
    }

    expect(colors, hasLength(2));
    for (final entry in colors) {
      final brightness = entry.containsKey('appearances')
          ? Brightness.dark
          : Brightness.light;
      expect(read(entry), appTheme(brightness).colorScheme.surface);
    }
    final screen = File(
      'ios/Runner/Base.lproj/LaunchScreen.storyboard',
    ).readAsStringSync();
    expect(screen, contains('key="backgroundColor" name="LaunchBackground"'));
    expect(screen, contains('image="LaunchImage"'));
  });
}
