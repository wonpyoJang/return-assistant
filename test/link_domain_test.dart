@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/landing.dart';

/// QR에 적는 도메인. 바꾸면 두 앱과 문서를 함께 바꾼다.
const _domain = 'return-judge.vercel.app';

void main() {
  String read(String path) => File(path).readAsStringSync();

  test('두 앱이 같은 도메인의 자전거 주소만 연다', () {
    final iphone = RegExp(
      '<string>applinks:(.+)</string>',
    ).allMatches(read('ios/Runner/Runner.entitlements'));
    expect([for (final match in iphone) match[1]], [_domain]);

    final android = read('android/app/src/main/AndroidManifest.xml');
    expect('android:host='.allMatches(android), hasLength(1));
    expect(android, contains('android:host="$_domain"'));
    expect(android, contains('android:pathPrefix="${AppPaths.bikes}/"'));
  });

  test('앱이 없으면 같은 주소에서 안내 페이지가 열린다', () {
    final table = jsonDecode(read('tool/judge/vercel.json')) as Map;
    expect([
      for (final rule in table['rewrites'] as List) (rule as Map)['source'],
    ], contains('${AppPaths.bikes}/:number'));
    expect(read('docs/landing.md'), contains('https://$_domain/b/A1234'));
  });
}
