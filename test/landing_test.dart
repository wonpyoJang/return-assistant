@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/landing.dart';

void main() {
  Landing? read(String link) => Landing.tryParse(Uri.parse(link));

  test('QR의 온전한 주소와 푸시의 짧은 주소를 같은 화면으로 읽는다', () {
    const bike = BikeLanding('A1234');
    expect(read('https://example.com/b/A1234?from=qr'), bike);
    expect(read('/b/A1234'), bike);
    expect(read('/ride'), const RideLanding());
    expect(read('/scan'), const ScanLanding());
  });

  test('번호의 모양은 화면이 보므로 틀린 번호도 넘긴다', () {
    expect(read('/b/%EA%B0%80%2F..'), const BikeLanding('가/..'));
  });

  test('다시 주소로 적어도 같은 화면이다', () {
    for (final landing in const [
      RideLanding(),
      ScanLanding(),
      BikeLanding('A1234'),
      BikeLanding('가/..?#'),
    ]) {
      expect(read(landing.location), landing);
    }
  });

  test('목록에 없는 주소와 앱 안에서만 여는 화면은 열지 않는다', () {
    for (final link in [
      '',
      '/',
      '/none',
      '/b',
      '/b/',
      '/b/A1234/x',
      '/ride/',
      AppPaths.faultReport,
      'https://example.com',
    ]) {
      expect(read(link), isNull, reason: link);
    }
  });

  test('문서의 표에 앱의 주소가 모두 있다', () {
    final doc = File('docs/landing.md').readAsStringSync();
    for (final path in [
      AppPaths.ride,
      AppPaths.scan,
      '${AppPaths.bikes}/:number',
      AppPaths.faultReport,
    ]) {
      expect(doc, contains('| `$path` |'));
    }
  });
}
