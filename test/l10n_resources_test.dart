@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _korean = RegExp('[가-힣]');
final _parameter = RegExp(r'\{(\w+)[,}]');
final _comment = RegExp(r'^\s*//');

/// 개발자가 보는 오류와 로그, 그 언어로 적어야 하는 언어 이름.
const _allowed = [
  'StateError(',
  'HttpException(',
  'FormatException(',
  'return failed(',
  "log('",
  "'한국어'",
];

Map<String, String> messages(File file) {
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  return {
    for (final MapEntry(:key, :value) in json.entries)
      if (!key.startsWith('@')) key: value as String,
  };
}

Set<String> parameters(String message) => {
  for (final match in _parameter.allMatches(message)) match[1]!,
};

void main() {
  final arb = {
    for (final file in Directory('lib/l10n').listSync().whereType<File>())
      if (file.path.endsWith('.arb')) file.uri.pathSegments.last: file,
  };
  final korean = messages(arb['app_ko.arb']!);
  final sources = [
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File &&
          file.path.endsWith('.dart') &&
          !file.path.contains('generated') &&
          // 서버가 주는 장소 이름을 흉내 낸 자료다.
          !file.path.endsWith('/fake_places.dart'))
        file,
  ];

  for (final MapEntry(key: name, value: file) in arb.entries) {
    test('$name: 빠지거나 남는 문구가 없고 매개변수가 같다', () {
      final translated = messages(file);
      expect(translated.keys.toSet(), korean.keys.toSet());
      for (final MapEntry(:key, :value) in translated.entries) {
        expect(value.trim(), isNotEmpty, reason: key);
        expect(parameters(value), parameters(korean[key]!), reason: key);
      }
    });
  }

  test('영어 문구에 한국어가 섞이지 않는다', () {
    final mixed = messages(arb['app_en.arb']!).values.where(_korean.hasMatch);
    expect(mixed, isEmpty);
  });

  test('쓰지 않는 문구가 없다', () {
    final code = sources.map((file) => file.readAsStringSync()).join();
    final unused = korean.keys.where(
      (key) => !RegExp('\\b$key\\b').hasMatch(code),
    );
    expect(unused, isEmpty);
  });

  test('화면 문구를 코드에 바로 적지 않는다', () {
    final found = [
      for (final file in sources)
        for (final (index, line) in file.readAsLinesSync().indexed)
          if (_korean.hasMatch(line) &&
              !_comment.hasMatch(line) &&
              !_allowed.any(line.contains))
            '${file.path}:${index + 1}',
    ];
    expect(found, isEmpty);
  });
}
