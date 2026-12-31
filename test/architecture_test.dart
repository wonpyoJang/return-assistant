@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 기능 안의 레이어마다 부를 수 있는 곳. 슬래시로 시작하면 같은 기능의 다른 레이어다.
/// `app`과 진입점은 모두를 조립하므로 뺀다.
const _mayUse = {
  'domain': ['core/result.dart'],
  'application': [
    '/domain/',
    'core/connection/connection.dart',
    'core/random_id.dart',
    'core/result.dart',
  ],
  'infrastructure': [
    '/domain/',
    'core/connection/connection.dart',
    'core/result.dart',
    'core/api_client.dart',
    'core/prefs_client.dart',
    'core/database_client.dart',
  ],
  'ui': [
    '/application/',
    '/domain/',
    'core/camera/',
    'core/connection/connection.dart',
    'core/result.dart',
    'core/screen_slide.dart',
    'core/sound/sound.dart',
    'design/',
    'l10n/',
  ],
};

/// 휴대폰이나 화면 없이도 돌아야 하는 레이어가 쓸 수 있는 바깥 코드.
const _pure = {
  'domain': {'dart:math', 'package:equatable'},
  'application': {
    'dart:async',
    'dart:math',
    'package:clock',
    'package:equatable',
    'package:riverpod',
  },
};

final _import = RegExp(r"^(?:import|export) '([^']+)'", multiLine: true);

Iterable<File> _dartFiles(Directory folder) => folder
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => file.path.endsWith('.dart'));

Iterable<String> _imports(File file) =>
    _import.allMatches(file.readAsStringSync()).map((match) => match[1]!);

/// 이 앱의 파일이면 `lib/` 아래의 경로, 바깥 코드면 null.
String? _inside(File file, String target) {
  const own = 'package:return_assistant/';
  if (target.startsWith(own)) return target.substring(own.length);
  if (Uri.parse(target).hasScheme) return null;
  return file.uri.resolve(target).path.substring('lib/'.length);
}

List<String> _wrong(
  Directory folder,
  bool Function(String target, String? inside) isAllowed,
) => [
  for (final file in _dartFiles(folder))
    for (final target in _imports(file))
      if (!isAllowed(target, _inside(file, target))) '${file.path} → $target',
];

void main() {
  final features = Directory('lib/features').listSync().cast<Directory>();

  for (final feature in features) {
    final home = feature.path.substring('lib/'.length);

    test('$home에는 정해진 레이어만 있다', () {
      final layers = feature.listSync().map((e) => e.path.split('/').last);
      expect(_mayUse.keys, containsAll(layers));
    });

    for (final MapEntry(key: layer, value: allowed) in _mayUse.entries) {
      test('$home의 $layer 레이어는 허락된 곳만 부른다', () {
        final folder = Directory('${feature.path}/$layer');
        if (!folder.existsSync()) return;
        final places = [
          '$home/$layer/',
          for (final place in allowed)
            place.startsWith('/') ? '$home$place' : place,
        ];
        final outside = _pure[layer];
        final wrong = _wrong(
          folder,
          (target, inside) => inside == null
              ? outside == null || outside.contains(target.split('/').first)
              : places.any(inside.startsWith),
        );
        expect(wrong, isEmpty);
      });
    }

    test('$home의 infrastructure 폴더는 dto만 함께 쓰고 서로 부르지 않는다', () {
      final layer = Directory('${feature.path}/infrastructure');
      if (!layer.existsSync()) return;
      final folders = layer.listSync();
      expect(folders, everyElement(isA<Directory>()));
      for (final folder in folders.cast<Directory>()) {
        final wrong = _wrong(
          folder,
          (_, inside) =>
              inside == null ||
              !inside.startsWith('$home/infrastructure/') ||
              inside.startsWith('$home/infrastructure/dto/') ||
              'lib/$inside'.startsWith('${folder.path}/'),
        );
        expect(wrong, isEmpty);
      }
    });

    test('$home의 화면 폴더는 parts만 함께 쓰고 서로 부르지 않는다', () {
      final ui = '$home/ui/';
      if (!Directory('lib/$ui').existsSync()) return;
      for (final folder in Directory('lib/$ui').listSync()) {
        if (folder is! Directory) continue;
        final wrong = _wrong(
          folder,
          (_, inside) =>
              inside == null ||
              !inside.startsWith(ui) ||
              inside == '${ui}labels.dart' ||
              inside.startsWith('${ui}parts/') ||
              'lib/$inside'.startsWith('${folder.path}/'),
        );
        expect(wrong, isEmpty);
      }
    });
  }

  /// 도메인 안에서 폴더마다 부를 수 있는 폴더.
  const inDomain = {
    'value_object': ['value_object'],
    'entity': ['value_object', 'entity'],
    'service': ['value_object', 'entity', 'service'],
    'interface': ['value_object', 'entity'],
  };
  for (final feature in features) {
    test('${feature.path}의 도메인은 값부터 한 방향으로만 부른다', () {
      final domain = '${feature.path}/domain';
      for (final entry in Directory(domain).listSync()) {
        final kind = entry.path.split('/').last;
        expect(inDomain.keys, contains(kind));
        final wrong = _wrong(
          entry as Directory,
          (_, inside) =>
              inside == null ||
              !'lib/$inside'.startsWith('$domain/') ||
              inDomain[kind]!.any(
                (k) => 'lib/$inside'.startsWith('$domain/$k/'),
              ),
        );
        expect(wrong, isEmpty);
      }
    });
  }

  test('인터페이스는 domain/interface에 모으고 그 안에는 구현을 두지 않는다', () {
    final type = RegExp(
      r'^(?:(?:abstract|base|final|interface|mixin|sealed) )*'
      r'(?:class|enum|mixin) \w+',
      multiLine: true,
    );
    var found = 0;
    for (final file in _dartFiles(Directory('lib/features'))) {
      final home = file.path.contains('/domain/interface/');
      for (final match in type.allMatches(file.readAsStringSync())) {
        final isInterface = match[0]!.startsWith('abstract interface class');
        expect(isInterface, home, reason: '${file.path}: ${match[0]}');
        if (isInterface) found++;
      }
    }
    expect(found, isPositive);
  });

  test('기능에서는 이름이 Client인 파일만 서버나 휴대폰 저장소와 통신한다', () {
    final users = [
      for (final file in _dartFiles(Directory('lib/features')))
        for (final target in _imports(file))
          if (_inside(file, target)
              case 'core/api_client.dart' ||
                  'core/prefs_client.dart' ||
                  'core/database_client.dart')
            file.path,
    ];
    expect(users, isNotEmpty);
    expect(users, everyElement(endsWith('_client.dart')));
  });

  test('SQLite는 core의 파일 하나만 안다', () {
    final users = [
      for (final file in _dartFiles(Directory('lib')))
        if (_imports(file).any((target) => target.contains('sqflite')))
          file.path,
    ];
    expect(users, ['lib/core/database_client.dart']);
  });

  test('application은 use_case, state, 부품 목록으로 나눈다', () {
    final useCase = RegExp(r'^  \S.* call\(', multiLine: true);
    final notifier = RegExp(r'extends Notifier<');
    final folders = <String>{};
    for (final file in _dartFiles(Directory('lib/features'))) {
      final path = file.path.split('/application/');
      if (path.length < 2) continue;
      final [folder, ...rest] = path.last.split('/');
      final code = file.readAsStringSync();
      if (rest.isEmpty) {
        expect(folder, endsWith('_parts.dart'), reason: file.path);
      } else {
        expect(['use_case', 'state'], contains(folder), reason: file.path);
        folders.add(folder);
      }
      expect(useCase.hasMatch(code), folder == 'use_case', reason: file.path);
      if (notifier.hasMatch(code)) expect(folder, 'state', reason: file.path);
    }
    expect(folders, {'use_case', 'state'});
  });

  test('유스케이스는 화면 상태도 Riverpod도 모른다', () {
    final wrong = [
      for (final file in _dartFiles(Directory('lib/features')))
        if (file.path.contains('/use_case/'))
          for (final target in _imports(file))
            if (target.contains('riverpod') ||
                (_inside(file, target)?.contains('/application/') ?? false))
              '${file.path} → $target',
    ];
    expect(wrong, isEmpty);
  });

  test('앱에 넣은 글꼴의 굵기만 쓴다', () {
    final bundled = RegExp(r'^ +weight: (\d+)$', multiLine: true)
        .allMatches(File('pubspec.yaml').readAsStringSync())
        .map((match) => match[1])
        .toSet();
    final weight = RegExp(r'FontWeight\.(?:w(\d+)|(\w+))');
    final users = [
      for (final file in _dartFiles(Directory('lib')))
        for (final match in weight.allMatches(file.readAsStringSync()))
          if (!bundled.contains(match[1])) '${file.path}: ${match[0]}',
    ];
    expect(bundled, isNotEmpty);
    expect(users, isEmpty);
  });

  test('화면 조각은 함수가 아니라 위젯 클래스로 나눈다', () {
    final helper = RegExp(
      r'^ *(?:static )?(?:Widget|List<Widget>) (?!(?:build|Function)\()\w+\(',
      multiLine: true,
    );
    final users = [
      for (final file in _dartFiles(Directory('lib')))
        if (helper.hasMatch(file.readAsStringSync())) file.path,
    ];
    expect(users, isEmpty);
  });

  for (final (shared, allowed) in [
    ('core', ['core/', 'design/tokens/']),
    ('design', ['design/']),
    ('l10n', ['l10n/']),
  ]) {
    test('$shared는 기능을 부르지 않는다', () {
      final wrong = _wrong(
        Directory('lib/$shared'),
        (_, inside) => inside == null || allowed.any(inside.startsWith),
      );
      expect(wrong, isEmpty);
    });
  }

  test('디자인 부품은 토큰과 다른 부품만 부른다', () {
    final wrong = _wrong(
      Directory('lib/design/components'),
      (_, inside) =>
          inside == null ||
          inside.startsWith('design/tokens/') ||
          inside.startsWith('design/components/'),
    );
    expect(wrong, isEmpty);
  });

  test('화면 틀은 토큰과 부품만 부른다', () {
    final wrong = _wrong(
      Directory('lib/design/layouts'),
      (_, inside) =>
          inside == null ||
          inside.startsWith('design/') && inside != 'design/design.dart',
    );
    expect(wrong, isEmpty);
  });

  test('디자인 파일은 모두 묶음 파일에 있다', () {
    final all = [
      for (final file in _dartFiles(Directory('lib/design')))
        if (!file.path.endsWith('design/design.dart'))
          file.path.substring('lib/design/'.length),
    ];
    expect(_imports(File('lib/design/design.dart')), unorderedEquals(all));
  });

  test('기능과 app은 디자인을 묶음 파일로만 부른다', () {
    final wrong = [
      for (final folder in ['features', 'app'])
        ..._wrong(
          Directory('lib/$folder'),
          (_, inside) =>
              inside == null ||
              !inside.startsWith('design/') ||
              inside == 'design/design.dart',
        ),
    ];
    expect(wrong, isEmpty);
  });

  test('디자인 부품과 틀은 모두 모아 보는 화면에 있다', () {
    final widget = RegExp(r'^class ([A-Z]\w*) extends', multiLine: true);
    final samples = File('lib/app/design_samples.dart').readAsStringSync();
    final missing = [
      for (final folder in ['components', 'layouts'])
        for (final file in _dartFiles(Directory('lib/design/$folder')))
          for (final match in widget.allMatches(file.readAsStringSync()))
            if (!samples.contains(RegExp("'${match[1]}(?: ·|')"))) match[1],
    ];
    expect(missing, isEmpty);
  });

  test('기능은 버튼을 직접 만들지 않고 디자인 부품을 쓴다', () {
    final button = RegExp(r'\b(?:Filled|Text|Outlined|Elevated)Button\b');
    final users = [
      for (final file in _dartFiles(Directory('lib/features')))
        if (button.hasMatch(file.readAsStringSync())) file.path,
    ];
    expect(users, isEmpty);
  });

  test('아이폰 앱의 진입점은 기능의 의존성을 직접 고르지 않는다', () {
    final parts = _imports(File('lib/main_phone.dart'));
    expect(parts.where((target) => target.contains('features/')), isEmpty);
  });

  test('넣어야 하는 부품은 아이폰 앱이 빠짐없이 넣는다', () {
    final missing = RegExp(r"(?:StateError|_missing)\('(\w+Provider)");
    final needed = {
      for (final file in _dartFiles(Directory('lib')))
        for (final match in missing.allMatches(file.readAsStringSync()))
          match[1]!,
    };
    final chosen = [
      File('lib/main_phone.dart'),
      // 웹 데모에만 넣은 의존성이 아이폰 앱에서 빠진 것을 가리지 않게 한다.
      for (final file in _dartFiles(Directory('lib/app/assembly')))
        if (!file.uri.pathSegments.last.startsWith('demo_')) file,
    ].map((file) => file.readAsStringSync()).join();
    expect(needed, hasLength(greaterThan(1)));
    expect(
      needed.where((name) => !chosen.contains('$name.overrideWith')),
      isEmpty,
    );
  });

  test('웹 데모 화면은 기능의 의존성을 직접 고르지 않는다', () {
    final chosen = File('lib/app/demo_page.dart').readAsStringSync();
    expect(chosen, isNot(contains('.overrideWith')));
  });

  test('조립 파일 하나는 기능 하나만 맡는다', () {
    for (final file in _dartFiles(Directory('lib/app/assembly'))) {
      final used = {
        for (final target in _imports(file))
          if (_inside(file, target)?.split('/') case [
            'features',
            final name,
            ...,
          ])
            name,
      };
      expect(used, hasLength(1), reason: file.path);
    }
  });

  test('주소와 화면 이동은 app과 진입점만 안다', () {
    final users = [
      for (final file in _dartFiles(Directory('lib')))
        if (_imports(file).any((target) => target.contains('go_router')))
          if (!file.path.startsWith('lib/app/')) file.path,
    ];
    expect(users, ['lib/main.dart']);
  });

  test('카메라 라이브러리는 core/camera에서만 부른다', () {
    final users = [
      for (final file in _dartFiles(Directory('lib')))
        if (_imports(file).any((target) => target.startsWith('package:camera')))
          file.path,
    ];
    expect(users, ['lib/core/camera/device_camera.dart']);
  });

  test('그림 라이브러리는 그림의 주인마다 한 파일에서만 부른다', () {
    final users = [
      for (final file in _dartFiles(Directory('lib')))
        if (_imports(
          file,
        ).any((target) => target.startsWith('package:vector_graphics')))
          file.path,
    ];
    expect(
      users,
      unorderedEquals([
        'lib/design/components/warning_sign.dart',
        'lib/features/return/ui/parts/pictures.dart',
      ]),
    );
  });

  test('로티 라이브러리는 app/splash.dart에서만 부른다', () {
    final users = [
      for (final file in _dartFiles(Directory('lib')))
        if (_imports(file).any((target) => target.startsWith('package:lottie')))
          file.path,
    ];
    expect(users, ['lib/app/splash.dart']);
  });

  test('휴대폰 저장소 라이브러리는 prefs_client.dart에서만 부른다', () {
    final users = [
      for (final file in _dartFiles(Directory('lib')))
        if (_imports(
          file,
        ).any((target) => target.startsWith('package:shared_preferences')))
          file.path,
    ];
    expect(users, ['lib/core/prefs_client.dart']);
  });

  test('HTTP는 api_client.dart 한 곳에서만 쓴다', () {
    final users = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          if (file.readAsStringSync().contains('HttpClient(')) file.path,
    ];
    expect(users, ['lib/core/api_client.dart']);
  });
}
