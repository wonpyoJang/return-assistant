@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/data/api_client.dart';

void main() {
  late HttpServer server;
  late ApiClient api;
  late HttpRequest asked;
  late List<int> received;
  var status = HttpStatus.ok;
  var reply = '{"ok": true}';

  setUp(() async {
    status = HttpStatus.ok;
    reply = '{"ok": true}';
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      asked = request;
      received = await request.expand((chunk) => chunk).toList();
      request.response
        ..statusCode = status
        ..write(reply);
      await request.response.close();
    });
    api = ApiClient(
      Uri.parse('http://127.0.0.1:${server.port}/api/'),
      token: 'app',
    );
    addTearDown(() async {
      api.close();
      await server.close(force: true);
    });
  });

  test('모든 요청에 인증을 붙이고, 부르는 쪽이 바꾸지 못한다', () async {
    for (final send in [
      () => api.get('judge'),
      () => api.postJson('judge', {'a': 1}),
      () => api.postBytes('judge', [1], headers: {'authorization': 'other'}),
    ]) {
      final answer = await send();
      expect(answer.body, {'ok': true});
      expect(asked.uri.path, '/api/judge');
      expect(asked.headers['authorization'], ['Bearer app']);
    }
  });

  test('한글이 든 JSON을 그대로 보낸다', () async {
    await api.postJson('label', {'where': '보도 위', 'right': null});
    expect(asked.method, 'POST');
    expect(jsonDecode(utf8.decode(received)), {'where': '보도 위', 'right': null});
  });

  test('실패한 답도 상태 번호와 내용을 돌려준다', () async {
    status = HttpStatus.unauthorized;
    reply = '{"error": "no"}';
    final answer = await api.get('judge');
    expect(answer.status, HttpStatus.unauthorized);
    expect(answer.body, {'error': 'no'});
  });

  test('JSON이 아닌 답과 끊긴 연결은 예외다', () async {
    reply = '<html>';
    await expectLater(api.get('judge'), throwsFormatException);
    await server.close(force: true);
    await expectLater(api.get('judge'), throwsA(isA<IOException>()));
  });
}
