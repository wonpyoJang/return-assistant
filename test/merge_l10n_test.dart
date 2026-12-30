@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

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

  // 크롬 시험은 `tool/`의 파일을 부르지 못해 명령으로 돌린다.
  ProcessResult merge([List<String> options = const []]) => Process.runSync(
    'dart',
    ['tool/merge_l10n.dart', root.path, ...options],
    stderrEncoding: utf8,
  );

  void expectWrong(List<String> messages) {
    final result = merge();
    expect(result.exitCode, 1);
    expect(result.stderr, stringContainsInOrder(messages));
    expect(Directory('${root.path}/merged').existsSync(), isFalse);
  }

  test('주인 이름 순서로 합치고, 문구가 바뀌면 다시 합치라고 알린다', () {
    arb('ride', 'ko', {'speed': '터보'});
    arb('common', 'ko', {'done': r'확인\n끝'});
    expect(merge(['--check']).exitCode, 1);
    expect(merge().exitCode, 0);
    expect(
      File('${root.path}/merged/app_ko.arb').readAsStringSync(),
      contains('"done": "확인\\n끝",\n  "speed"'),
    );
    expect(merge(['--check']).exitCode, 0);

    arb('ride', 'ko', {'speed': '느림'});
    expect(merge(['--check']).exitCode, 1);
  });

  test('서로 다른 주인이 같은 이름을 쓰면 멈춘다', () {
    arb('common', 'ko', {'done': '확인'});
    arb('ride', 'ko', {'done': '끝'});
    expectWrong(['done: common와 ride']);
  });

  test('한 파일에 같은 이름이 두 번 있으면 멈춘다', () {
    write(
      'ride/ride_ko.arb',
      '{\n  "@@locale": "ko",\n  "a": "1",\n  "a": "2"\n}\n',
    );
    expectWrong(['같은 이름이 두 번']);
  });

  test('언어마다 빠지거나 남는 문구를 모두 알린다', () {
    arb('ride', 'ko', {'a': '1', 'b': '2'});
    arb('ride', 'en', {'a': '1', 'c': '3'});
    expectWrong(['ride/en: b가 없다', 'ride/en: c는 ko에 없다']);
  });

  test('한 주인에게만 새 언어가 있으면 멈춘다', () {
    arb('common', 'ko', {'a': '1'});
    arb('ride', 'ko', {'b': '2'});
    arb('ride', 'en', {'b': '2'});
    expectWrong(['common: en 파일이 없다']);
  });

  test('주인 없는 파일과 잘못된 언어 표시를 알린다', () {
    write('app_ko.arb', '{}');
    write('ride/ride_ko.arb', '{\n  "@@locale": "en"\n}\n');
    expectWrong(['주인 폴더 안에', '@@locale이 ko이 아니다']);
  });
}
