@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/api_client.dart';
import 'package:return_assistant/core/result.dart';

const _ok = 'HTTP/1.1 200 OK\r\ncontent-length: 2\r\n\r\n{}';

/// 휴대폰과 서버 사이의 망이 말썽일 때. HTTP 서버로는 흉내 낼 수 없는
/// 연결의 고장이라 소켓을 직접 다룬다.
void main() {
  late ServerSocket server;
  late ApiClient api;
  late void Function(Socket socket, int order) act;
  var connections = 0;

  ApiClient open(String scheme, {Duration? attemptLimit}) => ApiClient(
    Uri.parse('$scheme://127.0.0.1:${server.port}/'),
    token: 'app',
    retryWaits: const [Duration.zero, Duration.zero],
    attemptLimit: attemptLimit ?? const Duration(milliseconds: 200),
    log: (_) {},
  );

  setUp(() async {
    connections = 0;
    server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((socket) {
      unawaited(socket.done.catchError((_) {}));
      act(socket, connections++);
    });
    api = open('http');
  });
  tearDown(() async {
    api.close();
    await server.close();
  });

  Object? problem(ApiResult result) => switch (result) {
    Ok() => null,
    Failed(:final failure) => failure.problem,
  };

  test('기지국이 바뀌어 맺어 둔 연결이 죽으면 새 연결로 다시 보낸다', () async {
    var moved = false;
    act = (socket, order) => socket.listen((_) {
      if (!moved || order > 0) socket.write(_ok);
    }, onError: (_) {});
    await api.get('judge');
    moved = true;
    expect(problem(await api.get('judge')), isNull);
    expect(connections, 2);
  });

  test('사진은 서버가 받았을 수 있어 답이 늦어도 다시 보내지 않는다', () async {
    act = (socket, _) => socket.listen((_) {}, onError: (_) {});
    final result = await api.postBytesOnce('judge', [
      1,
    ], limit: const Duration(milliseconds: 600));
    expect(problem(result), Failure.timedOut);
    expect(connections, 1);
  });

  test('연결을 맺다 끊기면 사진도 다시 보낸다', () async {
    act = (socket, _) =>
        socket.listen((_) => socket.destroy(), onError: (_) {});
    final secure = open('https');
    addTearDown(secure.close);
    final result = await secure.postBytesOnce('judge', [1]);
    expect(problem(result), Failure.unreachable);
    expect(connections, 3);
  });

  test('답이 조금씩 오면 한도에서 연결까지 끊는다', () async {
    final closed = Completer<void>();
    act = (socket, _) {
      Timer? drip;
      socket.listen(
        (_) {
          socket.write('HTTP/1.1 200 OK\r\ncontent-length: 9999\r\n\r\n{');
          drip ??= Timer.periodic(
            const Duration(milliseconds: 20),
            (_) => socket.write(' '),
          );
        },
        onError: (_) {},
        onDone: () {
          drip?.cancel();
          socket.destroy();
          if (!closed.isCompleted) closed.complete();
        },
      );
    };
    final result = await api.postBytesOnce('judge', [
      1,
    ], limit: const Duration(milliseconds: 200));
    expect(problem(result), Failure.timedOut);
    await closed.future.timeout(const Duration(seconds: 2));
  });
}
