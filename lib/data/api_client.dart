import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import '../domain/server_answer.dart';

typedef ApiReply = ({int status, Map<String, dynamic> body});

class ApiException implements Exception {
  const ApiException(this.problem, this.path, this.cause, {this.status});

  final ServerProblem problem;
  final String path;
  final Object cause;

  /// 답을 읽지 못했어도 서버가 보낸 상태 번호는 남긴다.
  final int? status;

  @override
  String toString() => 'ApiException(${problem.name}, $path, $status, $cause)';
}

/// 우리 서버와 HTTP로 JSON을 주고받는다. 주소, 인증, 연결, 시간 한도, 다시
/// 보내기는 여기서만 다룬다. 답의 뜻은 부르는 쪽이 읽는다.
/// 끝내 답을 받지 못하면 까닭과 상관없이 [ApiException]을 던진다.
class ApiClient {
  ApiClient(
    this.base, {
    required this.token,
    this.log = _developerLog,
    this.retryWaits = const [
      Duration(milliseconds: 300),
      Duration(milliseconds: 900),
    ],
  });

  /// 다시 보내기와 그 사이 쉬는 시간까지 모두 더한 한도.
  static const defaultLimit = Duration(seconds: 10);

  /// 개발 도구에만 보이고 배포한 앱에서는 아무 일도 하지 않는다.
  static void _developerLog(String line) => developer.log(line, name: 'api');

  /// 서버가 잠깐 답하지 못할 때 오는 상태 번호.
  static const _passing = {
    HttpStatus.badGateway,
    HttpStatus.serviceUnavailable,
    HttpStatus.gatewayTimeout,
  };

  final Uri base;
  final String token;

  /// 토큰과 주고받은 내용은 넘기지 않는다.
  final void Function(String line) log;

  /// 다시 보내기 전에 쉬는 시간. 개수가 곧 다시 보내는 횟수다.
  final List<Duration> retryWaits;
  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
  bool _closed = false;

  Future<ApiReply> get(String path) => _send(_Call('GET', path));

  /// 답을 못 받으면 또 보내므로, 두 번 받아도 괜찮은 요청에만 쓴다.
  Future<ApiReply> postJson(String path, Map<String, Object?> body) =>
      _send(_Call('POST', path, bytes: utf8.encode(jsonEncode(body))));

  /// 서버가 받았을지 모르면 다시 보내지 않는다. 닿지 못했을 때만 또 보낸다.
  Future<ApiReply> postBytesOnce(
    String path,
    List<int> bytes, {
    Map<String, String> headers = const {},
    Duration limit = defaultLimit,
  }) => _send(
    _Call('POST', path, bytes: bytes, headers: headers, repeatable: false),
    limit: limit,
  );

  Future<ApiReply> _send(_Call call, {Duration limit = defaultLimit}) =>
      _sendWithRetries(call).timeout(
        limit,
        onTimeout: () {
          call.giveUp();
          log('${call.name}: ${limit.inSeconds}초가 지나 그만둠');
          throw ApiException(ServerProblem.timedOut, call.path, '$limit');
        },
      );

  Future<ApiReply> _sendWithRetries(_Call call) async {
    for (final wait in retryWaits) {
      try {
        final reply = await _sendOnce(call);
        if (!_mayRetry(call, status: reply.status)) return reply;
      } on ApiException catch (failed) {
        final ApiException(:problem, :status) = failed;
        if (!_mayRetry(call, problem: problem, status: status)) rethrow;
      }
      log('${call.name}: ${wait.inMilliseconds}ms 뒤 다시 보냄');
      await Future<void>.delayed(wait);
    }
    return _sendOnce(call);
  }

  bool _mayRetry(_Call call, {ServerProblem? problem, int? status}) =>
      switch (problem) {
        ServerProblem.unreachable => true,
        ServerProblem.disconnected => call.repeatable,
        null || ServerProblem.unreadable =>
          call.repeatable && _passing.contains(status),
        _ => false,
      };

  /// 통신에서 생길 수 있는 실패를 모두 [ApiException]으로 바꾼다.
  Future<ApiReply> _sendOnce(_Call call) async {
    final clock = Stopwatch()..start();
    var connected = false;
    int? status;
    ApiException failed(ServerProblem problem, Object cause) {
      // 앱이 스스로 끊은 것을 통신 고장으로 읽지 않게 한다.
      final seen = switch (problem) {
        _ when _closed => ServerProblem.closed,
        _ when call.givenUp => ServerProblem.timedOut,
        _ => problem,
      };
      log(
        '${call.name}: ${seen.name} ${status ?? '-'} '
        '${clock.elapsedMilliseconds}ms ($cause)',
      );
      return ApiException(seen, call.path, cause, status: status);
    }

    if (_closed) throw failed(ServerProblem.closed, '닫힌 뒤의 요청');
    try {
      final uri = base.resolve(call.path);
      final request = await _client.openUrl(call.method, uri);
      connected = true;
      call.connected(request);
      call.headers.forEach(request.headers.set);
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      request
        ..contentLength = call.bytes.length
        ..add(call.bytes);
      final response = await request.close();
      status = response.statusCode;
      final body = jsonDecode(await utf8.decodeStream(response));
      if (body is! Map<String, dynamic>) {
        throw const FormatException('JSON 객체가 아니다');
      }
      log('${call.name}: $status ${clock.elapsedMilliseconds}ms');
      return (status: status, body: body);
    } on TlsException catch (cause) {
      throw failed(ServerProblem.insecure, cause);
    } on FormatException catch (cause) {
      // 답의 내용에 이용자의 자료가 있을 수 있어 까닭만 남긴다.
      throw failed(ServerProblem.unreadable, cause.message);
    } on IOException catch (cause) {
      throw failed(
        connected ? ServerProblem.disconnected : ServerProblem.unreachable,
        cause,
      );
    }
  }

  /// 오가던 요청도 끊는다.
  void close() {
    _closed = true;
    _client.close(force: true);
  }
}

/// 다시 보내더라도 하나로 치는 요청.
class _Call {
  _Call(
    this.method,
    this.path, {
    this.bytes = const [],
    this.headers = const {},
    this.repeatable = true,
  });

  final String method;
  final String path;
  final List<int> bytes;
  final Map<String, String> headers;
  final bool repeatable;

  String get name => '$method $path';

  HttpClientRequest? _request;
  bool givenUp = false;

  /// 한도가 지난 뒤에 이어졌으면 뒤늦게 보내지 않는다.
  void connected(HttpClientRequest request) {
    _request = request;
    if (!givenUp) return;
    request.abort();
    throw HttpException('한도가 지나 그만둔 요청 $path');
  }

  void giveUp() {
    givenUp = true;
    _request?.abort();
  }
}
