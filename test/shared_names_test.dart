@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/landing.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/dto/judge_dto.dart';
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

  test('서버가 묻는 문제를 앱이 같은 순서로 모두 알아듣는다', () {
    final asked = names(
      read('tool/judge/check.py'),
      'class Check(BaseModel):',
      '\n\n',
      RegExp(r'(\w+): bool'),
    ).toSet().difference({'vehicle', 'visible'});
    final list = (jsonDecode(read('tool/judge/issues.json')) as List)
        .cast<Map<String, dynamic>>();
    final order = [for (final issue in list) issue['field'] as String];
    expect(order.toSet(), asked);

    ParkingIssue? heard(Iterable<String> found) => JudgeCheckDto.fromJson({
      'vehicle': true,
      'visible': true,
      'where': '',
      for (final key in asked) key: found.contains(key),
    }).toVerdict().issue;
    final alone = [
      for (final key in order) heard([key]),
    ];
    expect(
      alone.toSet(),
      {...ParkingIssue.values}..remove(ParkingIssue.noVehicle),
    );
    final served = [for (final issue in list) issue['code']];
    expect([
      for (final issue in alone) NoticeRequestDto.serverName(issue!),
    ], served);
    for (var i = 0; i < order.length; i++) {
      expect(heard(order.skip(i)), alone[i], reason: order[i]);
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
