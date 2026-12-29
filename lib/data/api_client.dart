import 'dart:convert';
import 'dart:io';

typedef ApiReply = ({int status, Map<String, dynamic> body});

/// 우리 서버와 HTTP로 JSON을 주고받는다. 주소, 인증, 연결은 여기서만 다룬다.
/// 답의 뜻은 부르는 쪽이 읽는다. 연결하지 못하면 예외를 그대로 던진다.
class ApiClient {
  ApiClient(this.base, {required this.token});

  final Uri base;
  final String token;
  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 3);

  Future<ApiReply> get(String path) => _send('GET', path);

  Future<ApiReply> postJson(String path, Map<String, Object?> body) =>
      _send('POST', path, bytes: utf8.encode(jsonEncode(body)));

  Future<ApiReply> postBytes(
    String path,
    List<int> bytes, {
    Map<String, String> headers = const {},
  }) => _send('POST', path, bytes: bytes, headers: headers);

  Future<ApiReply> _send(
    String method,
    String path, {
    List<int> bytes = const [],
    Map<String, String> headers = const {},
  }) async {
    final request = await _client.openUrl(method, base.resolve(path));
    headers.forEach(request.headers.set);
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    request
      ..contentLength = bytes.length
      ..add(bytes);
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    return (
      status: response.statusCode,
      body: jsonDecode(text) as Map<String, dynamic>,
    );
  }

  /// 오가던 요청도 끊는다.
  void close() => _client.close(force: true);
}
