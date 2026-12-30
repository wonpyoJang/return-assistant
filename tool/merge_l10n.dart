import 'dart:convert';
import 'dart:io';

/// 나눠 적은 문구를 `gen-l10n`이 읽는 한 벌로 합친다. 저장소 맨 위에서 돌린다.
///
///     dart run tool/merge_l10n.dart && flutter gen-l10n
///
/// `gen-l10n`은 폴더 하나에서 언어마다 파일 하나만 읽는다.
/// `--check`는 쓰지 않고 합친 파일이 지금 문구와 같은지만 본다.
/// 적는 방법은 docs/l10n.md에 있다.
void main(List<String> arguments) {
  final onlyCheck = arguments.contains('--check');
  final folders = arguments.where((argument) => argument != '--check');
  final root = Directory(folders.firstOrNull ?? 'lib/l10n');
  try {
    _merge(root).forEach((path, text) {
      final file = File('${root.path}/$path');
      if (!onlyCheck) {
        file
          ..createSync(recursive: true)
          ..writeAsStringSync(text);
        stdout.writeln(file.path);
      } else if (!file.existsSync() || file.readAsStringSync() != text) {
        stderr.writeln(
          '${file.path}: 다시 합쳐야 한다. '
          'dart run tool/merge_l10n.dart && flutter gen-l10n',
        );
        exitCode = 1;
      }
    });
  } on FormatException catch (error) {
    stderr.writeln(error.message);
    exitCode = 1;
  }
}

typedef _Arb = Map<String, dynamic>;

const _template = 'ko';
const _notOwners = {'merged', 'generated'};
const _json = JsonEncoder.withIndent('  ');

/// [root] 아래의 경로와 합친 내용. 잘못이 있으면 모두 모아 던진다.
Map<String, String> _merge(Directory root) {
  final wrong = <String>[];
  final sources = _read(root, wrong);
  final locales = {for (final arbs in sources.values) ...arbs.keys};
  final merged = {
    for (final locale in locales.toList()..sort())
      locale: <String, dynamic>{
        '@@locale': locale,
        '@@x-generated': 'tool/merge_l10n.dart가 만든다. 직접 고치지 않는다.',
      },
  };

  final owners = <String, String>{};
  sources.forEach((owner, arbs) {
    final template = arbs[_template] ?? const {};
    for (final key in template.keys.where(_isMessage)) {
      final other = owners[key];
      if (other != null) wrong.add('$key: $other와 $owner에 모두 있다');
      owners[key] = owner;
    }
    for (final locale in locales) {
      final arb = arbs[locale];
      if (arb == null) {
        wrong.add('$owner: $locale 파일이 없다');
        continue;
      }
      wrong.addAll([
        for (final key in template.keys.where(_isMessage))
          if (!arb.containsKey(key)) '$owner/$locale: $key가 없다',
        for (final key in arb.keys.where(_isMessage))
          if (!template.containsKey(key))
            '$owner/$locale: $key는 $_template에 없다',
        for (final key in arb.keys)
          if (_isNote(key) && !arb.containsKey(key.substring(1)))
            '$owner/$locale: $key가 설명하는 문구가 없다',
      ]);
      merged[locale]!.addAll({
        for (final MapEntry(:key, :value) in arb.entries)
          if (!key.startsWith('@@')) key: value,
      });
    }
  });

  if (wrong.isNotEmpty) throw FormatException(wrong.join('\n'));
  return {
    for (final MapEntry(key: locale, value: arb) in merged.entries)
      'merged/app_$locale.arb': '${_json.convert(arb)}\n',
  };
}

bool _isMessage(String key) => !key.startsWith('@');
bool _isNote(String key) => key.startsWith('@') && !key.startsWith('@@');

/// 주인, 언어 순서로 찾는 원본.
Map<String, Map<String, _Arb>> _read(Directory root, List<String> wrong) {
  final sources = <String, Map<String, _Arb>>{};
  final folders = root.listSync().where(
    (entry) => !_notOwners.contains(_name(entry)),
  );
  for (final folder in _sorted(folders)) {
    if (folder is! Directory) {
      wrong.add('${folder.path}: 주인 폴더 안에 두어야 한다');
      continue;
    }
    final owner = _name(folder);
    final fileName = RegExp('^${RegExp.escape(owner)}_([a-z]+)\\.arb\$');
    for (final file in _sorted(folder.listSync())) {
      final locale = fileName.firstMatch(_name(file))?[1];
      if (file is! File || locale == null) {
        wrong.add('${file.path}: 이름이 ${owner}_언어.arb가 아니다');
        continue;
      }
      final text = file.readAsStringSync();
      final _Arb arb;
      try {
        arb = jsonDecode(text) as _Arb;
      } on FormatException catch (error) {
        wrong.add('${file.path}: JSON이 아니다. ${error.message}');
        continue;
      }
      if (arb['@@locale'] != locale) {
        wrong.add('${file.path}: @@locale이 $locale이 아니다');
      }
      // 같은 이름을 두 번 적으면 jsonDecode가 앞의 것을 말없이 버린다.
      if ('${_json.convert(arb)}\n' != text) {
        wrong.add('${file.path}: 같은 이름이 두 번 있거나 줄 모양이 다르다');
      }
      (sources[owner] ??= {})[locale] = arb;
    }
  }
  return sources;
}

List<FileSystemEntity> _sorted(Iterable<FileSystemEntity> entries) =>
    entries.toList()..sort((a, b) => a.path.compareTo(b.path));

String _name(FileSystemEntity entry) => entry.path.split('/').last;
