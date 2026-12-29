import 'dart:async';
import 'dart:convert';
import 'dart:io';

typedef ApiReply = ({int status, Map<String, dynamic> body});

/// 우리 서버와 HTTP로 JSON을 주고받는다. 주소, 인증, 연결, 시간 한도, 다시
/// 보내기는 여기서만 다룬다. 답의 뜻은 부르는 쪽이 읽는다.
/// 끝내 답을 받지 못하면 [IOException]이나 [TimeoutException]을 던진다.
class ApiClient {
  ApiClient(
    this.base, {
    required this.token,
    this.retryWaits = const [
      Duration(milliseconds: 300),
      Duration(milliseconds: 900),
    ],
  });

  /// 다시 보내기와 그 사이 쉬는 시간까지 모두 더한 한도.
  static const defaultLimit = Duration(seconds: 10);

  /// 서버가 잠깐 답하지 못할 때 오는 상태 번호.
  static const _passing = {
    HttpStatus.badGateway,
    HttpStatus.serviceUnavailable,
    HttpStatus.gatewayTimeout,
  };

  final Uri base;
  final String token;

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
          throw TimeoutException('${call.method} ${call.path}', limit);
        },
      );

  Future<ApiReply> _sendWithRetries(_Call call) async {
    for (final wait in retryWaits) {
      try {
        final reply = await _sendOnce(call);
        if (!call.repeatable || !_passing.contains(reply.status)) return reply;
      } on SocketException {
        if (!call.mayRepeat) rethrow;
      } on HttpException {
        if (!call.mayRepeat) rethrow;
      }
      await Future<void>.delayed(wait);
      if (_closed) throw HttpException('통신을 닫아 그만둔 요청 ${call.path}');
    }
    return _sendOnce(call);
  }

  Future<ApiReply> _sendOnce(_Call call) async {
    final request = await _client.openUrl(call.method, base.resolve(call.path));
    call.connected(request);
    call.headers.forEach(request.headers.set);
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    request
      ..contentLength = call.bytes.length
      ..add(call.bytes);
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    return (
      status: response.statusCode,
      body: jsonDecode(text) as Map<String, dynamic>,
    );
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

  HttpClientRequest? _request;
  bool _givenUp = false;

  /// 연결되지 않았다면 서버는 이 요청을 모른다.
  bool get mayRepeat => !_givenUp && (repeatable || _request == null);

  /// 한도가 지난 뒤에 이어졌으면 뒤늦게 보내지 않는다.
  void connected(HttpClientRequest request) {
    _request = request;
    if (!_givenUp) return;
    request.abort();
    throw HttpException('한도가 지나 그만둔 요청 $path');
  }

  void giveUp() {
    _givenUp = true;
    _request?.abort();
  }
}
