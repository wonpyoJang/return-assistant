@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/api_client.dart';
import 'package:return_assistant/core/result.dart';

/// 아무도 보증하지 않는 인증서. 개인 키를 저장소에 두지 않게 그때 만든다.
Future<SecurityContext> selfSigned() async {
  final folder = await Directory.systemTemp.createTemp('cert');
  addTearDown(() => folder.delete(recursive: true));
  final (key, cert) = ('${folder.path}/key', '${folder.path}/cert');
  final made = await Process.run('openssl', [
    ...['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-days', '1'],
    ...['-subj', '/CN=127.0.0.1', '-keyout', key, '-out', cert],
  ]);
  expect(made.exitCode, 0, reason: '${made.stderr}');
  return SecurityContext()
    ..useCertificateChain(cert)
    ..usePrivateKey(key);
}

void main() {
  late HttpServer server;
  late ApiClient api;
  late HttpRequest asked;
  late List<int> received;
  var status = HttpStatus.ok;
  var reply = '{"ok": true}';

  /// 앞에서부터 하나씩 꺼내 답을 바꾼다. 비면 평소처럼 답한다.
  final trouble = <void Function(HttpRequest)>[];
  var asks = 0;
  final lines = <String>[];

  setUp(() async {
    status = HttpStatus.ok;
    reply = '{"ok": true}';
    trouble.clear();
    asks = 0;
    lines.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      asked = request;
      received = await request.expand((chunk) => chunk).toList();
      asks++;
      if (trouble.isNotEmpty) return trouble.removeAt(0)(request);
      request.response
        ..statusCode = status
        ..write(reply);
      await request.response.close();
    });
    api = ApiClient(
      Uri.parse('http://127.0.0.1:${server.port}/api/'),
      token: 'app',
      retryWaits: const [Duration.zero, Duration.zero],
      log: lines.add,
    );
    addTearDown(() async {
      api.close();
      await server.close(force: true);
    });
  });

  Matcher failsWith(Failure problem) => completion(
    isA<Failed<ApiReply, ApiFailure>>().having(
      (result) => result.failure.problem,
      'problem',
      problem,
    ),
  );

  ApiReply replyOf(ApiResult result) =>
      (result as Ok<ApiReply, ApiFailure>).value;

  test('모든 요청에 인증을 붙이고, 호출하는 쪽이 바꾸지 못한다', () async {
    for (final send in [
      () => api.get('judge'),
      () => api.postJson('judge', {'a': 1}),
      () =>
          api.postBytesOnce('judge', [1], headers: {'authorization': 'other'}),
    ]) {
      final answer = replyOf(await send());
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
    final answer = replyOf(await api.get('judge'));
    expect(answer.status, HttpStatus.unauthorized);
    expect(answer.body, {'error': 'no'});
  });

  void busy(HttpRequest request) {
    request.response
      ..statusCode = HttpStatus.serviceUnavailable
      ..write('{"error": "busy"}');
    unawaited(request.response.close());
  }

  Future<void> cut(HttpRequest request) async {
    final socket = await request.response.detachSocket(writeHeaders: false);
    socket.destroy();
  }

  void silent(HttpRequest request) {}

  group('겹친 요청', () {
    late List<Completer<void>> answers;
    late List<String> order;
    setUp(() {
      answers = List.generate(3, (_) => Completer());
      order = [];
      trouble.addAll([
        for (final (at, answer) in answers.indexed)
          (request) async {
            order.add('$at 받음 ${request.uri.path}');
            await answer.future;
            order.add('$at 답함');
            request.response.write('{"at": $at}');
            await request.response.close();
          },
      ]);
    });

    /// 컴퓨터가 바쁘면 늦게 닿으므로 [count]개가 올 때까지 기다린다. 그 뒤로
    /// 더 오는지도 잠깐 본다.
    Future<void> arrive(int count) async {
      const step = Duration(milliseconds: 20);
      while (asks < count) {
        await Future<void>.delayed(step);
      }
      await Future<void>.delayed(step * 3);
      expect(asks, count);
    }

    test('같은 곳에 남기는 요청은 앞의 답이 온 뒤 차례로 보낸다', () async {
      final first = api.postJson('label', {'right': true});
      final second = api.postJson('label', {'right': false});
      await arrive(1);
      answers[0].complete();
      answers[1].complete();
      expect(replyOf(await first).body, {'at': 0});
      expect(replyOf(await second).body, {'at': 1});
      expect(order, ['0 받음 /api/label', '0 답함', '1 받음 /api/label', '1 답함']);
      expect(jsonDecode(utf8.decode(received)), {'right': false});
    });

    test('앞의 요청이 실패해도 다음 것을 보낸다', () async {
      trouble
        ..clear()
        ..addAll([
          for (var i = 0; i < 3; i++)
            (request) async =>
                (await request.response.detachSocket()).destroy(),
        ]);
      final first = api.postJson('label', {});
      final second = api.postJson('label', {});
      await expectLater(first, failsWith(Failure.disconnected));
      expect(replyOf(await second).body, {'ok': true});
    });

    test('사진과 다른 곳의 요청은 앞의 답을 기다리지 않는다', () async {
      final all = [
        api.postBytesOnce('judge', [1]),
        api.postBytesOnce('judge', [2]),
        api.postJson('label', {}),
      ];
      await arrive(3);
      for (final answer in answers) {
        answer.complete();
      }
      await Future.wait(all);
    });

    test('한꺼번에 오가는 요청은 한도를 넘지 않는다', () async {
      trouble.clear();
      final gate = Completer<void>();
      const extra = 2;
      for (var i = 0; i < ApiClient.maxAtOnce + extra; i++) {
        trouble.add((request) async {
          await gate.future;
          request.response.write('{}');
          await request.response.close();
        });
      }
      final all = [
        for (var i = 0; i < ApiClient.maxAtOnce + extra; i++)
          api.postBytesOnce('judge', [i]),
      ];
      await arrive(ApiClient.maxAtOnce);
      gate.complete();
      expect(await Future.wait(all), everyElement(isA<Ok<Object?, Object?>>()));
    });

    test('같은 것을 물으면 묻고 있던 답을 함께 받고, 끝난 뒤에는 새로 묻는다', () async {
      final both = [api.get('judge'), api.get('judge')];
      await arrive(1);
      answers[0].complete();
      for (final result in await Future.wait(both)) {
        expect(replyOf(result).body, {'at': 0});
      }
      answers[1].complete();
      expect(replyOf(await api.get('judge')).body, {'at': 1});
      expect(asks, 2);
    });
  });

  test('잠깐 끊기거나 서버가 바쁘면 재시도해 답을 받는다', () async {
    trouble.addAll([busy, cut]);
    final answer = replyOf(await api.postJson('label', {'id': 'a'}));
    expect(answer.status, HttpStatus.ok);
    expect(asks, 3);
    expect(jsonDecode(utf8.decode(received)), {'id': 'a'});
  });

  test('계속 실패하면 두 번만 더 보내고 그 답을 돌려준다', () async {
    trouble.addAll([busy, busy, busy, busy]);
    final answer = replyOf(await api.get('judge'));
    expect(answer.status, HttpStatus.serviceUnavailable);
    expect(asks, 3);
  });

  test('거절한 답에는 재시도하지 않는다', () async {
    for (status in [400, 401, 429, 500]) {
      asks = 0;
      expect(replyOf(await api.get('judge')).status, status);
      expect(asks, 1, reason: '$status');
    }
  });

  test('한 번만 보낼 요청은 서버가 받았으면 재시도하지 않는다', () async {
    trouble.add(busy);
    final answer = replyOf(await api.postBytesOnce('judge', [1]));
    expect((answer.status, asks), (HttpStatus.serviceUnavailable, 1));

    trouble.add(cut);
    await expectLater(
      api.postBytesOnce('judge', [1]),
      failsWith(Failure.disconnected),
    );
    expect(asks, 2);
  });

  test('한 번만 보낼 요청도 서버에 닿지 못했으면 재시도한다', () async {
    final port = server.port;
    await server.close(force: true);
    final patient = ApiClient(
      Uri.parse('http://127.0.0.1:$port/api/'),
      token: 'app',
      retryWaits: const [Duration(milliseconds: 500)],
    );
    addTearDown(patient.close);
    final answer = patient.postBytesOnce('judge', [1]);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final back = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    addTearDown(() => back.close(force: true));
    back.listen((request) {
      request.response.write('{"back": true}');
      unawaited(request.response.close());
    });
    expect(replyOf(await answer).body, {'back': true});
  });

  test('답이 오지 않으면 한도에서 그만두고 재시도하지 않는다', () async {
    trouble.add(silent);
    await expectLater(
      api.postBytesOnce('judge', [1], limit: const Duration(milliseconds: 200)),
      failsWith(Failure.timedOut),
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(asks, 1);
    expect(replyOf(await api.get('judge')).status, HttpStatus.ok);
  });

  test('쉬는 사이 한도가 지나면 뒤늦게 보내지 않는다', () async {
    final port = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final closed = port.port;
    await port.close();
    final away = ApiClient(
      Uri.parse('http://127.0.0.1:$closed/'),
      token: 'app',
      retryWaits: const [Duration(milliseconds: 300)],
    );
    addTearDown(away.close);
    await expectLater(
      away.postBytesOnce('x', [1], limit: const Duration(milliseconds: 100)),
      failsWith(Failure.timedOut),
    );
    final late = await HttpServer.bind(InternetAddress.loopbackIPv4, closed);
    addTearDown(() => late.close(force: true));
    var came = 0;
    late.listen((_) => came++);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(came, 0);
  });

  test('쉬는 사이 통신을 닫으면 예외로 끝난다', () async {
    final closing = ApiClient(
      api.base,
      token: 'app',
      retryWaits: const [Duration(milliseconds: 100)],
    );
    trouble.add(busy);
    final answer = closing.get('judge');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    closing.close();
    await expectLater(answer, failsWith(Failure.closed));
    expect(asks, 1);
  });

  Future<void> raw(HttpRequest request, String text) async {
    final socket = await request.response.detachSocket(writeHeaders: false);
    socket.write(text);
    await socket.flush();
    socket.destroy();
  }

  void replyBytes(HttpRequest request, List<int> bytes, [int status = 200]) {
    request.response
      ..statusCode = status
      ..add(bytes);
    unawaited(request.response.close());
  }

  for (final (name, answer, problem, times) in [
    ('답 없이 끊김', cut, Failure.disconnected, 3),
    (
      '답하다가 끊김',
      (HttpRequest request) =>
          raw(request, 'HTTP/1.1 200 OK\r\ncontent-length: 99\r\n\r\n{"a"'),
      Failure.disconnected,
      3,
    ),
    (
      'HTTP가 아닌 답',
      (HttpRequest request) => raw(request, 'hello\r\n\r\n'),
      Failure.disconnected,
      3,
    ),
    (
      'JSON이 아닌 답',
      (HttpRequest request) => replyBytes(request, utf8.encode('<html>')),
      Failure.unreadable,
      1,
    ),
    (
      '객체가 아닌 JSON',
      (HttpRequest request) => replyBytes(request, utf8.encode('[1]')),
      Failure.unreadable,
      1,
    ),
    (
      '깨진 글자',
      (HttpRequest request) => replyBytes(request, [0xff, 0xfe]),
      Failure.unreadable,
      1,
    ),
    (
      'HTML로 온 502',
      (HttpRequest request) => replyBytes(request, utf8.encode('<html>'), 502),
      Failure.unreadable,
      3,
    ),
  ]) {
    test('$name: ${problem.name}로 알리고 $times번 보낸다', () async {
      trouble.addAll([answer, answer, answer, answer]);
      await expectLater(api.get('judge'), failsWith(problem));
      expect(asks, times);
      expect(lines.where((line) => line.contains(problem.name)).length, times);
    });
  }

  test('닿지 못함, 믿을 수 없는 인증서, 닫힌 통신도 같은 예외다', () async {
    Future<void> check(Uri base, Failure problem) async {
      final other = ApiClient(base, token: 'app', retryWaits: const []);
      addTearDown(other.close);
      await expectLater(other.get('judge'), failsWith(problem));
    }

    await check(Uri.parse('http://nope.invalid/'), Failure.unreachable);
    // 말없이 끊는 서버로는 인증서를 믿지 못하는 경우를 흉내 낼 수 없다.
    final secure = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      await selfSigned(),
    );
    addTearDown(() => secure.close(force: true));
    secure.listen((_) {}, onError: (_) {});
    await check(
      Uri.parse('https://127.0.0.1:${secure.port}/'),
      Failure.insecure,
    );
    api.close();
    await expectLater(api.get('judge'), failsWith(Failure.closed));
  });

  test('로그로 무슨 일이 있었는지 따라갈 수 있다', () async {
    trouble.addAll([busy, cut]);
    await api.postJson('label', {'id': 'secret-photo'});
    expect(lines, [
      matches(r'^POST label: 503 \d+ms$'),
      'POST label: 0ms 뒤 다시 보냄',
      matches(r'^POST label: disconnected - \d+ms'),
      'POST label: 0ms 뒤 다시 보냄',
      matches(r'^POST label: 200 \d+ms$'),
    ]);
  });

  test('로그와 실패에 토큰과 주고받은 내용을 남기지 않는다', () async {
    final other = ApiClient(
      api.base,
      token: 'very-secret',
      retryWaits: const [],
      log: lines.add,
    );
    addTearDown(other.close);
    reply = 'private-reply';
    final result = await other.postJson('label', {'id': 'private-photo'});
    final all = '$lines ${(result as Failed<ApiReply, ApiFailure>).failure}';
    expect(all, isNot(contains('very-secret')));
    expect(all, isNot(contains('private')));
  });
}
