@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/merge_l10n.dart';

void main() {
  late Directory root;

  setUp(() => root = Directory.systemTemp.createTempSync('l10n'));
  tearDown(() => root.deleteSync(recursive: true));

  void write(String path, String body) => File('${root.path}/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(body);

  /// 줄 모양까지 맞는 파일 하나.
  void arb(String owner, String locale, Map<String, String> messages) => write(
    '$owner/${owner}_$locale.arb',
    [
      '{\n  "@@locale": "$locale"',
      for (final MapEntry(:key, :value) in messages.entries)
        ',\n  "$key": "$value"',
      '\n}\n',
    ].join(),
  );

  Matcher failsWith(String text) => throwsA(
    isA<FormatException>().having((e) => e.message, 'message', contains(text)),
  );

  test('주인 이름 순서로 합치고 다시 합쳐도 같다', () {
    arb('ride', 'ko', {'speed': '터보'});
    arb('common', 'ko', {'done': '확인\\n끝'});
    final merged = mergeL10n(root);
    expect(merged.keys, ['merged/app_ko.arb']);
    expect(merged.values.single, contains('"done": "확인\\n끝",\n  "speed"'));

    merged.forEach(write);
    expect(mergeL10n(root), merged);
  });

  test('서로 다른 주인이 같은 이름을 쓰면 멈춘다', () {
    arb('common', 'ko', {'done': '확인'});
    arb('ride', 'ko', {'done': '끝'});
    expect(() => mergeL10n(root), failsWith('done: common와 ride'));
  });

  test('한 파일에 같은 이름이 두 번 있으면 멈춘다', () {
    write(
      'ride/ride_ko.arb',
      '{\n  "@@locale": "ko",\n  "a": "1",\n  "a": "2"\n}\n',
    );
    expect(() => mergeL10n(root), failsWith('같은 이름이 두 번'));
  });

  test('언어마다 빠지거나 남는 문구를 모두 알린다', () {
    arb('ride', 'ko', {'a': '1', 'b': '2'});
    arb('ride', 'en', {'a': '1', 'c': '3'});
    expect(() => mergeL10n(root), failsWith('ride/en: b가 없다'));
    expect(() => mergeL10n(root), failsWith('ride/en: c는 ko에 없다'));
  });

  test('한 주인에게만 새 언어가 있으면 멈춘다', () {
    arb('common', 'ko', {'a': '1'});
    arb('ride', 'ko', {'b': '2'});
    arb('ride', 'en', {'b': '2'});
    expect(() => mergeL10n(root), failsWith('common: en 파일이 없다'));
  });

  test('주인 없는 파일과 잘못된 언어 표시를 알린다', () {
    write('app_ko.arb', '{}');
    write('ride/ride_ko.arb', '{\n  "@@locale": "en"\n}\n');
    expect(() => mergeL10n(root), failsWith('주인 폴더 안에'));
    expect(() => mergeL10n(root), failsWith('@@locale이 ko이 아니다'));
  });
}
