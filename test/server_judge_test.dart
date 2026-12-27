@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/data/server_judge.dart';
import 'package:return_assistant/domain/parking_judge.dart';

const _fine = {
  'where': '보도 위',
  'visible': true,
  'on_tactile': false,
  'blocks_crosswalk': false,
  'fallen': false,
  'on_road': false,
};

void main() {
  test('문제가 없으면 잘 세운 것으로 본다', () {
    final verdict = verdictFrom(_fine);
    expect(verdict.issue, isNull);
    expect(verdict.confidence, 1);
  });

  test('쓰러져 점자블록을 막으면 점자블록을 먼저 알린다', () {
    final verdict = verdictFrom({..._fine, 'on_tactile': true, 'fallen': true});
    expect(verdict.issue, ParkingIssue.tactilePaving);
  });

  test('잘 보이지 않으면 문제가 있다고 해도 확신하지 않는다', () {
    final verdict = verdictFrom({
      ..._fine,
      'visible': false,
      'on_tactile': true,
    });
    expect(verdict.confidence, 0);
  });

  group('서버', () {
    late HttpServer server;
    late ServerJudge judge;
    late File photo;
    Map<String, Object?> reply = {};
    late HttpRequest asked;
    List<int> received = [];

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        asked = request;
        received = await request.expand((chunk) => chunk).toList();
        request.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(reply));
        await request.response.close();
      });
      judge = ServerJudge(
        Uri.parse('http://127.0.0.1:${server.port}/api/'),
        token: 'app',
      );
      final folder = await Directory.systemTemp.createTemp('judge');
      photo = File('${folder.path}/a.jpg')..writeAsBytesSync([1, 2, 3]);
      addTearDown(() async {
        judge.close();
        await server.close(force: true);
        await folder.delete(recursive: true);
      });
    });

    test('사진을 보내고 답을 받는다', () async {
      reply = {
        'check': {..._fine, 'blocks_crosswalk': true},
        'seconds': 1.5,
        'id': 'shot-1',
      };
      final verdict = await judge.judge(ParkingPhoto('a', path: photo.path));
      expect(received, [1, 2, 3]);
      expect(verdict.issue, ParkingIssue.crosswalk);
      expect(asked.uri.path, '/api/judge');
      expect(asked.headers.value('authorization'), 'Bearer app');
      expect(judge.lastAnswer.value!.text, '보도 위 (1.5초)');
      expect(judge.lastAnswer.value!.shotId, 'shot-1');
    });

    test('답이 없으면 실패로 알린다', () async {
      reply = {'check': null, 'error': 'APITimeoutError'};
      expect(
        judge.judge(ParkingPhoto('a', path: photo.path)),
        throwsA(isA<HttpException>()),
      );
    });

    test('의견을 사진 번호와 함께 보낸다', () async {
      reply = {'ok': true};
      expect(await judge.label('shot-1', right: false), isTrue);
      expect(asked.uri.path, '/api/label');
      expect(jsonDecode(utf8.decode(received)), {
        'id': 'shot-1',
        'right': false,
      });
    });

    test('서버가 꺼져 있으면 연결 안 됨으로 본다', () async {
      expect(await judge.reachable(), isTrue);
      await server.close(force: true);
      expect(await judge.reachable(), isFalse);
      expect(await judge.label('shot-1', right: true), isFalse);
    });
  });
}
