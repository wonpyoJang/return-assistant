@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/theme.dart';
import 'package:return_assistant/design/design.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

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

  test('푸시의 묶음과 누르면 열 화면의 이름이 서버와 같다', () {
    String kotlin(String name) =>
        read('kotlin/dev/sample/return_assistant/$name.kt');
    final server = File('tool/judge/fcm.py').readAsStringSync();
    expect(kotlin('LateNotice'), contains('CHANNEL = "late_notice"'));
    expect(server, contains('CHANNEL = "late_notice"'));
    expect(kotlin('MainActivity'), contains('getStringExtra("link")'));
    expect(server, contains('message["data"] = {"link": link}'));
  });

  test('주행 표시의 색이 앱과 같다', () {
    String hex(Color color) =>
        color.toARGB32().toRadixString(16).substring(2).toUpperCase();
    final light = read('res/values/colors.xml');
    final dark = read('res/values-night/colors.xml');
    expect(light, contains('ride">#${hex(DesignColors.info.light)}'));
    expect(dark, contains('ride">#${hex(DesignColors.info.dark)}'));
    expect(light, contains('ride_pending">#${hex(DesignColors.warning)}'));
  });

  test('휴대폰 설정에서 앱이 아는 언어를 모두 고를 수 있다', () {
    expect(
      read('AndroidManifest.xml'),
      contains('android:localeConfig="@xml/locales_config"'),
    );
    final listed = RegExp(
      r'<locale android:name="(\w+)"',
    ).allMatches(read('res/xml/locales_config.xml')).map((m) => m[1]);
    expect(listed.toSet(), {
      for (final locale in AppLocalizations.supportedLocales)
        locale.languageCode,
    });
  });

  test('앱을 켜기만 한 사람을 구글에 알리지 않는다', () {
    expect(
      read('AndroidManifest.xml'),
      matches(
        RegExp(
          r'"firebase_messaging_auto_init_enabled"\s+android:value="false"',
        ),
      ),
    );
  });
}
