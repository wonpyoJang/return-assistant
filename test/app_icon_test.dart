@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/design/design.dart';

const _ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
const _android = 'android/app/src/main/res';

String _hex(Color color) =>
    '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

void main() {
  test('아이폰의 아이콘은 밝은 것, 어두운 것, 물들인 것이 모두 있다', () {
    final contents =
        jsonDecode(File('$_ios/Contents.json').readAsStringSync())
            as Map<String, dynamic>;
    final names = [
      for (final image in contents['images'] as List)
        (image as Map<String, dynamic>)['filename'] as String,
    ];
    expect(names, hasLength(3));
    for (final name in names) {
      final header = File('$_ios/$name').readAsBytesSync().buffer.asByteData();
      expect((header.getUint32(16), header.getUint32(20)), (1024, 1024));
    }
    // 투명한 곳이 있으면 앱스토어가 받지 않는다.
    final png = File('$_ios/${names.first}').readAsBytesSync();
    expect(png[25], 2, reason: '투명도가 없는 PNG');
  });

  test('안드로이드의 아이콘은 앱의 색을 쓰고 한 가지 색으로도 바뀐다', () {
    String read(String path) => File('$_android/$path').readAsStringSync();
    expect(
      read('values/ic_launcher_background.xml'),
      contains(_hex(DesignColors.pin)),
    );
    expect(
      read('drawable/ic_launcher_foreground.xml'),
      contains(_hex(DesignColors.warning)),
    );
    expect(read('mipmap-anydpi/ic_launcher.xml'), contains('<monochrome'));
  });
}
