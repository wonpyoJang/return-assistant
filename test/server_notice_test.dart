@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/api_client.dart';
import 'package:return_assistant/features/return/infrastructure/dto/notice_dto.dart';
import 'package:return_assistant/features/return/infrastructure/fake/no_notice.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/server/judge_client.dart';
import 'package:return_assistant/features/return/infrastructure/server/server_notice.dart';

class _Phone extends NoNotice {
  final shown = <ParkingIssue?>[];

  @override
  void finish(String photoId, {ParkingIssue? issue}) => shown.add(issue);
}

void main() {
  late HttpServer server;
  late _Phone phone;
  late ServerNotice notice;
  PushAddress? address;
  final asked = <(String, Object?)>[];
  late Completer<void> firstAsk;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final body = jsonDecode(await utf8.decodeStream(request));
      asked.add((request.uri.path, body));
      if (!firstAsk.isCompleted) firstAsk.complete();
      request.response
        ..statusCode = 500
        ..write('{}');
      await request.response.close();
    });
    final api = ApiClient(
      Uri.parse('http://127.0.0.1:${server.port}/api/'),
      token: 'app',
    );
    asked.clear();
    firstAsk = Completer();
    address = (device: 'ab12', os: PushOs.android);
    phone = _Phone();
    notice = ServerNotice(
      JudgeClient(api),
      device: phone,
      address: () async => address,
      words: (issue) => (title: issue.name, body: '옮겨 주세요.'),
      link: '/ride',
    );
    addTearDown(() async {
      api.close();
      await server.close(force: true);
    });
  });

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 100));

  test('알릴 문제와 글을 서버의 이름으로 맡긴다', () async {
    notice.entrust('a', {ParkingIssue.tactilePaving, ParkingIssue.noVehicle});
    await firstAsk.future;
    await settle();
    expect(asked, hasLength(1), reason: '서버가 실패해도 다시 보내지 않는다');
    expect(asked.single.$1, '/api/notice');
    expect(asked.single.$2, {
      'id': 'a',
      'device': 'ab12',
      'os': 'android',
      'link': '/ride',
      'notices': {
        'tactile': {'title': 'tactilePaving', 'body': '옮겨 주세요.'},
      },
    });
  });

  test('맡길 문제나 푸시 주소가 없으면 보내지 않는다', () async {
    notice
      ..entrust('a', {})
      ..entrust('a', {ParkingIssue.noVehicle});
    address = null;
    notice.entrust('a', {ParkingIssue.road});
    await settle();
    expect(asked, isEmpty);
  });

  test('맡긴 뒤에도 앱이 살아 있으면 휴대폰에서 알린다', () async {
    notice
      ..entrust('a', {ParkingIssue.road})
      ..finish('a', issue: ParkingIssue.road);
    await settle();
    expect(phone.shown, [ParkingIssue.road]);
  });
}
