@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/theme.dart';

const _main = 'android/app/src/main';

void main() {
  String read(String path) => File('$_main/$path').readAsStringSync();

  test('켜지는 동안의 바탕이 앱의 바탕과 같다', () {
    for (final (folder, brightness) in [
      ('values', Brightness.light),
      ('values-night', Brightness.dark),
    ]) {
      final hex = RegExp(
        'launch_background">#([0-9A-F]{6})<',
      ).firstMatch(read('res/$folder/colors.xml'))!.group(1)!;
      expect(
        Color(int.parse('FF$hex', radix: 16)),
        appTheme(brightness).colorScheme.surface,
      );
      for (final version in ['', '-v31']) {
        final styles = read('res/$folder$version/styles.xml');
        expect(
          '@color/launch_background'.allMatches(styles),
          hasLength(version.isEmpty ? 2 : 3),
        );
      }
    }
  });

  test('하던 반납이 다른 휴대폰으로 옮겨 가지 않는다', () {
    expect(
      read('AndroidManifest.xml'),
      contains('android:allowBackup="false"'),
    );
    expect(
      '<exclude domain="sharedpref" />'.allMatches(
        read('res/xml/data_extraction_rules.xml'),
      ),
      hasLength(2),
    );
  });
}
