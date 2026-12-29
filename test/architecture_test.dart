@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 층마다 부를 수 있는 다른 층. `app`과 시작점은 모두를 조립하므로 뺀다.
const _mayUse = {
  'domain': <String>{},
  'application': {'domain'},
  'data': {'domain'},
  'l10n': {'domain'},
  'ui': {'application', 'domain', 'l10n'},
};

/// 기기나 화면 없이도 돌아야 하는 층이 쓸 수 있는 바깥 코드.
const _pure = {
  'domain': {'dart:math', 'package:equatable'},
  'application': {
    'dart:async',
    'dart:math',
    'package:bloc',
    'package:clock',
    'package:equatable',
  },
};

final _import = RegExp(r"^(?:import|export) '([^']+)'", multiLine: true);

Iterable<String> _imports(File file) =>
    _import.allMatches(file.readAsStringSync()).map((match) => match[1]!);

void main() {
  for (final MapEntry(key: layer, value: allowed) in _mayUse.entries) {
    test('$layer 층은 허락된 층만 부른다', () {
      final files = Directory('lib/$layer')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'));
      expect(files, isNotEmpty);
      final wrong = [
        for (final file in files)
          for (final target in _imports(file))
            if (!_isAllowed(file, target, layer, allowed))
              '${file.path} → $target',
      ];
      expect(wrong, isEmpty);
    });
  }

  test('data의 폴더는 dto만 함께 쓰고 서로 부르지 않는다', () {
    final folders = Directory('lib/data').listSync();
    expect(folders, everyElement(isA<Directory>()));
    final wrong = [
      for (final folder in folders.cast<Directory>())
        for (final file in folder.listSync(recursive: true).whereType<File>())
          for (final target in _imports(file))
            if (file.uri.resolve(target).path case final used
                when used.startsWith('lib/data/') &&
                    !used.startsWith('lib/data/dto/') &&
                    !used.startsWith('${folder.path}/'))
              '${file.path} → $target',
    ];
    expect(wrong, isEmpty);
  });

  test('HTTP는 api_client.dart 한 곳에서만 쓴다', () {
    final users = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          if (file.readAsStringSync().contains('HttpClient(')) file.path,
    ];
    expect(users, ['lib/data/server/api_client.dart']);
  });
}

bool _isAllowed(File file, String target, String layer, Set<String> allowed) {
  final uri = Uri.parse(target);
  if (uri.hasScheme && !target.startsWith('package:return_assistant/')) {
    final outside = _pure[layer];
    return outside == null || outside.contains(target.split('/').first);
  }
  final path = uri.hasScheme
      ? 'lib/${target.split('/').skip(1).join('/')}'
      : file.uri.resolveUri(uri).path;
  final used = path.split('/')[1];
  return used == layer || allowed.contains(used);
}
