import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:riverpod/riverpod.dart';

import 'result.dart';

typedef ApiReply = ({int status, Map<String, dynamic> body});

/// [status]는 답을 읽지 못했어도 서버가 보낸 상태 번호다.
typedef ApiFailure = ({Failure problem, int? status});

typedef ApiResult = Result<ApiReply, ApiFailure>;

/// 주소와 시크릿은 진입점만 안다.
final apiClientProvider = Provider<ApiClient>(
  (_) => throw StateError('apiClientProvider에 부품을 넣어야 한다'),
);

/// 우리 서버와 HTTP로 JSON을 주고받는다. 주소, 인증, 연결, 타임아웃,
/// 재시도는 여기서만 다룬다. 답의 뜻은 호출하는 쪽이 읽는다.
/// 끝내 답을 받지 못하면 던지지 않고 [Failed]를 돌려준다.
class ApiClient {
  ApiClient(
    this.base, {
    required this.token,
    this.log = _developerLog,
    this.retryWaits = const [
      Duration(milliseconds: 300),
      Duration(milliseconds: 900),
    ],
    this.attemptLimit = const Duration(seconds: 4),
    Random? random,
  }) : _random = random ?? Random();

  /// 재시도와 그 사이 쉬는 시간까지 모두 더한 한도.
  static const defaultLimit = Duration(seconds: 10);

  /// 한꺼번에 오가는 요청의 한도. 넘치면 자리가 날 때까지 기다린다.
  static const maxAtOnce = 6;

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

  /// 재시도 간격(백오프). 개수가 곧 재시도 횟수다. 통신이 돌아온 순간 모두가
  /// 한꺼번에 보내지 않게, 실제로는 그 절반에서 한 배 반 사이를 쉰다.
  final List<Duration> retryWaits;

  /// 연결한 뒤 답을 기다리는 한 번의 한도. 기지국이 바뀌면 맺어 둔 연결이
  /// 소리 없이 죽으므로, 일찍 끊고 새 연결로 재시도한다. 두 번 받아도 괜찮은
  /// 요청에만 쓴다.
  final Duration attemptLimit;
  final Random _random;
  final _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 3)
    ..maxConnectionsPerHost = maxAtOnce;
  bool _closed = false;

  /// 지금 묻고 있는 것.
  final _asking = <String, Future<ApiResult>>{};

  /// 주소마다 맨 나중에 줄 선 요청.
  final _lastPosts = <String, Future<ApiResult>>{};

  /// 같은 것을 이미 묻고 있으면 그 답을 함께 받는다.
  Future<ApiResult> get(String path) =>
      _asking[path] ??= _send(_Call('GET', path)).whenComplete(() {
        _asking.remove(path);
      });

  /// 답을 못 받으면 또 보내므로, 두 번 받아도 괜찮은 요청에만 쓴다.
  /// 같은 주소에는 하나씩 차례로 보낸다. 다시 보낸 앞의 것이 뒤의 것을 덮지
  /// 않게 한다.
  Future<ApiResult> postJson(String path, Map<String, Object?> body) {
    final call = _Call('POST', path, bytes: utf8.encode(jsonEncode(body)));
    final before = _lastPosts[path];
    final reply = before == null
        ? _send(call)
        : before.then((_) => _send(call));
    _lastPosts[path] = reply;
    return reply.whenComplete(() {
      if (identical(_lastPosts[path], reply)) _lastPosts.remove(path);
    });
  }

  /// 서버가 받았을지 모르면 재시도하지 않는다. 닿지 못했을 때만 또 보낸다.
  /// 오래 기다리는 요청이라 줄 세우지 않는다. 앞 사진의 늦은 답이 다음 사진의
  /// 판정을 막으면 안 된다.
  Future<ApiResult> postBytesOnce(
    String path,
    List<int> bytes, {
    Map<String, String> headers = const {},
    Duration limit = defaultLimit,
  }) => _send(
    _Call('POST', path, bytes: bytes, headers: headers, repeatable: false),
    limit: limit,
  );

  Future<ApiResult> _send(_Call call, {Duration limit = defaultLimit}) =>
      _sendWithRetries(call).timeout(
        limit,
        onTimeout: () {
          call.giveUp();
          log('${call.name}: ${limit.inSeconds}초가 지나 그만둠');
          return const Failed((problem: Failure.timedOut, status: null));
        },
      );

  Future<ApiResult> _sendWithRetries(_Call call) async {
    for (final wait in retryWaits) {
      final result = await _sendOnce(call);
      final retry = switch (result) {
        Ok(:final value) => _mayRetry(call, status: value.status),
        Failed(failure: (:final problem, :final status)) => _mayRetry(
          call,
          problem: problem,
          status: status,
        ),
      };
      if (!retry) return result;
      final rest = wait * (0.5 + _random.nextDouble());
      log('${call.name}: ${rest.inMilliseconds}ms 뒤 다시 보냄');
      await Future<void>.delayed(rest);
    }
    return _sendOnce(call);
  }

  bool _mayRetry(_Call call, {Failure? problem, int? status}) =>
      switch (problem) {
        Failure.unreachable => true,
        Failure.disconnected ||
        Failure.timedOut => call.repeatable && !call.givenUp,
        null ||
        Failure.unreadable => call.repeatable && _passing.contains(status),
        _ => false,
      };

  /// 통신에서 생길 수 있는 실패를 모두 [Failed]로 바꾼다.
  Future<ApiResult> _sendOnce(_Call call) async {
    final clock = Stopwatch()..start();
    var connected = false;
    var tooSlow = false;
    Timer? timer;
    int? status;
    ApiResult failed(Failure problem, Object cause) {
      // 앱이 스스로 끊은 것을 통신 고장으로 읽지 않게 한다.
      final seen = switch (problem) {
        _ when _closed => Failure.closed,
        _ when call.givenUp || tooSlow => Failure.timedOut,
        _ => problem,
      };
      log(
        '${call.name}: ${seen.name} ${status ?? '-'} '
        '${clock.elapsedMilliseconds}ms ($cause)',
      );
      return Failed((problem: seen, status: status));
    }

    if (_closed) return failed(Failure.closed, '닫힌 뒤의 요청');
    try {
      final uri = base.resolve(call.path);
      final request = await _client.openUrl(call.method, uri);
      connected = true;
      call.connected(request);
      if (call.repeatable) {
        timer = Timer(attemptLimit, () {
          tooSlow = true;
          call.cut();
        });
      }
      call.headers.forEach(request.headers.set);
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      request
        ..contentLength = call.bytes.length
        ..add(call.bytes);
      final response = await request.close();
      status = response.statusCode;
      final body = jsonDecode(utf8.decode(await call.read(response)));
      if (body is! Map<String, dynamic>) {
        throw const FormatException('JSON 객체가 아니다');
      }
      log('${call.name}: $status ${clock.elapsedMilliseconds}ms');
      return Ok((status: status, body: body));
    } on HandshakeException catch (cause) {
      // 인증서가 틀렸으면 까닭이 있고, 맺다가 끊겼으면 없다.
      return failed(
        cause.osError == null ? Failure.unreachable : Failure.insecure,
        cause,
      );
    } on TlsException catch (cause) {
      return failed(Failure.insecure, cause);
    } on FormatException catch (cause) {
      // 답의 내용에 이용자의 자료가 있을 수 있어 까닭만 남긴다.
      return failed(Failure.unreadable, cause.message);
    } on IOException catch (cause) {
      return failed(
        connected ? Failure.disconnected : Failure.unreachable,
        cause,
      );
    } finally {
      timer?.cancel();
    }
  }

  /// 오가던 요청도 끊는다.
  void close() {
    _closed = true;
    _client.close(force: true);
  }
}

/// 재시도를 모두 묶어 한 건으로 세는 요청.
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
  StreamSubscription<List<int>>? _reading;
  Completer<List<int>>? _body;
  bool givenUp = false;

  /// 한도가 지난 뒤에 이어졌으면 뒤늦게 보내지 않는다.
  void connected(HttpClientRequest request) {
    _request = request;
    if (!givenUp) return;
    request.abort();
    throw HttpException('한도가 지나 그만둔 요청 $path');
  }

  /// 답의 내용. [cut]하면 오던 것도 버리고 예외로 끝난다.
  Future<List<int>> read(HttpClientResponse response) {
    final body = _body = Completer<List<int>>();
    final bytes = BytesBuilder(copy: false);
    _reading = response.listen(
      bytes.add,
      onError: body.completeError,
      onDone: () => body.complete(bytes.takeBytes()),
      cancelOnError: true,
    );
    return body.future;
  }

  void giveUp() {
    givenUp = true;
    cut();
  }

  /// 답이 오기 시작한 뒤에는 요청을 그만둬도 연결이 남아, 읽기도 끊는다.
  void cut() {
    _request?.abort();
    unawaited(_reading?.cancel());
    if (_body case final body? when !body.isCompleted) {
      body.completeError(HttpException('기다리다 끊은 요청 $path'));
    }
  }
}
