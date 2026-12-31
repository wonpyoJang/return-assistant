@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/landing.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/dto/notice_dto.dart';

String read(String path) => File(path).readAsStringSync();

/// [start]부터 그 묶음이 닫힐 때까지에서 이름만 뽑는다.
List<String> names(String text, String start, String end, RegExp name) {
  final from = text.indexOf(start);
  expect(from, isNot(-1), reason: '「$start」를 찾지 못했다');
  final body = text.substring(from + start.length);
  return [
    for (final match in name.allMatches(body.substring(0, body.indexOf(end))))
      match[1]!,
  ];
}

void main() {
  final pythonKey = RegExp(r'"(\w+)":');

  test('반납 결과의 이름이 앱, 서버, 관리 화면에서 같다', () {
    final app = {
      'passed',
      for (final reason in ReviewReason.values) reason.name,
    };
    final server = names(
      read('tool/judge/shots.py'),
      '\nRESULTS = {',
      '\n}',
      pythonKey,
    );
    final page = names(
      read('tool/judge/ops.html'),
      'const RESULTS = {',
      '};',
      RegExp(r'(\w+): \['),
    );
    expect(server.toSet(), app);
    expect(page.toSet(), app);
  });

  test('서버가 이용자에게 알리는 문제를 앱이 같은 순서로 모두 안다', () {
    final list = (jsonDecode(read('tool/judge/issues.json')) as List)
        .cast<Map<String, dynamic>>();
    final codes = [for (final issue in list) issue['code'] as String];
    final known = [
      for (final issue in ParkingIssue.values)
        if (issue.needsMove) ?issue.code,
    ];
    expect(known, codes.where(known.contains));
    for (final issue in list) {
      final family = IssueFamily.values.byName(issue['family'] as String);
      final found = ParkingIssue.of(issue['code'] as String, family);
      expect(found.family, family, reason: '$issue');
      if (issue['stage'] == 'advise') {
        expect(found.code, issue['code'], reason: '앱에 그림과 문구가 없다');
      }
    }
  });

  test('앱이 말하는 휴대폰의 이름과 보내는 주소를 서버가 알아듣는다', () {
    final server = read('tool/judge/api/notice.py');
    for (final os in PushOs.values) {
      expect(server, contains('"${os.name}": '));
    }
    final link = RegExp(
      r'LINK = re\.compile\(r"(.+)", re',
    ).firstMatch(server)![1]!;
    for (final landing in const [RideLanding(), BikeLanding('A1234')]) {
      expect(landing.location, matches('^$link\$'));
    }
  });

  test('관리 화면의 역할과 조치 이름이 용어 사전에 있다', () {
    final glossary = read('docs/glossary.md');
    final firstWord = RegExp(r'\w+"?: [(\[]\s*"([^"]+)"');
    final roles = names(
      read('tool/judge/staff.py'),
      '\nROLES = {',
      '\n}',
      firstWord,
    );
    final actions = names(
      read('tool/judge/ops.html'),
      'const ACTIONS = {',
      '};',
      firstWord,
    );
    expect(roles, hasLength(4));
    expect(actions, hasLength(4));
    for (final name in [...roles, ...actions, '확인할 것', '맡길 것']) {
      expect(glossary, contains(name));
    }
  });

  test('문제와 확인 까닭이 용어 사전에 있다', () {
    final glossary = read('docs/glossary.md');
    for (final name in [
      for (final issue in ParkingIssue.values) issue.name,
      for (final reason in ReviewReason.values) reason.name,
    ]) {
      expect(glossary, contains('`$name`'));
    }
  });
}
