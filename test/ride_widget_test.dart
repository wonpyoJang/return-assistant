@TestOn('vm')
library;

import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/design/design.dart';

void main() {
  test('아이폰 잠금 화면의 색이 앱과 같다', () {
    final written = {
      for (final match in RegExp(
        r'let (\w+) = Color\(hex: 0x([0-9A-F]{6})\)',
      ).allMatches(File('ios/RideWidget/RideColors.swift').readAsStringSync()))
        match[1]: Color(int.parse('FF${match[2]}', radix: 16)),
    };
    expect(written, {
      'surface': DesignColors.surface.light,
      'surfaceDark': DesignColors.surfaceLow.dark,
      for (final (name, tone) in [
        ('onSurface', DesignColors.onSurface),
        ('onSurfaceQuiet', DesignColors.onSurfaceQuiet),
        ('info', DesignColors.info),
        ('infoGround', DesignColors.infoGround),
      ]) ...{name: tone.light, '${name}Dark': tone.dark},
      'warning': DesignColors.warning,
      'onWarning': DesignColors.onWarning,
    });
  });

  test('위젯은 앱과 같은 버전으로 나가고 앱이 실시간 현황을 켠다', () {
    final widget = File('ios/RideWidget/Info.plist').readAsStringSync();
    expect(widget, contains(r'$(FLUTTER_BUILD_NUMBER)'));
    expect(widget, contains(r'$(FLUTTER_BUILD_NAME)'));
    expect(
      File('ios/Runner/Info.plist').readAsStringSync(),
      matches(RegExp(r'NSSupportsLiveActivities</key>\s+<true/>')),
    );
  });
}
