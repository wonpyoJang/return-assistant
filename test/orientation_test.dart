@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final plist = File('ios/Runner/Info.plist').readAsStringSync();
  Iterable<String> directions(String key) =>
      RegExp('UIInterfaceOrientation(?!s)([A-Za-z]+)<')
          .allMatches(plist.split('<key>$key</key>')[1].split('</array>').first)
          .map((match) => match[1]!);

  test('아이폰은 세로로만, 아이패드는 네 방향으로 쓴다', () {
    expect(directions('UISupportedInterfaceOrientations'), ['Portrait']);
    expect(directions('UISupportedInterfaceOrientations~ipad'), hasLength(4));
  });

  test('안드로이드는 켤 때와 화면 크기가 바뀔 때 방향을 정한다', () {
    final activity = File(
      'android/app/src/main/kotlin/dev/sample/return_assistant/MainActivity.kt',
    ).readAsStringSync();
    for (final moment in ['onCreate(', 'onConfigurationChanged(']) {
      final body = activity.split('fun $moment')[1].split('\n    }').first;
      expect(body, contains('keepPhoneUpright('), reason: moment);
    }
  });
}
