import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../domain/parking_judge.dart';

/// [shotId]가 없으면 서버가 사진을 저장하지 못한 것이다.
class ServerAnswer {
  const ServerAnswer(this.text, {this.shotId});
  final String text;
  final String? shotId;
}

/// 우리 서버(tool/judge/api)를 거쳐 Gemini에 묻는다.
/// 앱에 API 키를 넣지 않으려고 서버를 거친다.
class ServerJudge implements ParkingJudge {
  ServerJudge(this.base, {required this.token});

  final Uri base;
  final String token;
  final lastAnswer = ValueNotifier<ServerAnswer?>(null);
  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
  bool _closed = false;

  /// 잠든 서버를 깨우는 일도 겸한다.
  Future<bool> reachable() async {
    try {
      final (status, _) = await _send('GET', 'judge');
      return status == HttpStatus.ok;
    } on Exception {
      return false;
    }
  }

  @override
  Future<Verdict> judge(ParkingPhoto photo) async {
    lastAnswer.value = null;
    final path = photo.path;
    if (path == null) throw StateError('사진이 없다');
    final bytes = await File(path).readAsBytes();
    final (status, body) = await _send('POST', 'judge', bytes);
    final check = body['check'] as Map<String, dynamic>?;
    if (check == null) {
      _show(ServerAnswer('답 없음 (${body['error']})'));
      throw HttpException('판정 없음 $status');
    }
    _show(
      ServerAnswer(
        '${check['where']} (${body['seconds']}초)',
        shotId: body['id'] as String?,
      ),
    );
    return verdictFrom(check);
  }

  Future<bool> label(String shotId, {required bool right}) async {
    final body = utf8.encode(jsonEncode({'id': shotId, 'right': right}));
    try {
      final (status, _) = await _send('POST', 'label', body);
      return status == HttpStatus.ok;
    } on Exception {
      return false;
    }
  }

  Future<(int, Map<String, dynamic>)> _send(
    String method,
    String path, [
    List<int> bytes = const [],
  ]) async {
    final request = await _client.openUrl(method, base.resolve(path));
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    request
      ..contentLength = bytes.length
      ..add(bytes);
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    return (response.statusCode, jsonDecode(text) as Map<String, dynamic>);
  }

  /// 4초를 넘겨 화면이 닫힌 뒤에 답이 올 수 있다.
  void _show(ServerAnswer answer) {
    if (!_closed) lastAnswer.value = answer;
  }

  void close() {
    _closed = true;
    _client.close(force: true);
    lastAnswer.dispose();
  }
}

/// Gemini의 확신 점수는 틀릴 때도 높아서 받지 않는다.
/// 잘 보이지 않는다고 하면 확신이 없는 것으로 본다.
Verdict verdictFrom(Map<String, dynamic> check) {
  if (check['visible'] != true) return const Verdict(confidence: 0);
  final issue = switch (check) {
    {'on_tactile': true} => ParkingIssue.tactilePaving,
    {'blocks_crosswalk': true} => ParkingIssue.crosswalk,
    {'on_road': true} => ParkingIssue.road,
    {'fallen': true} => ParkingIssue.fallen,
    _ => null,
  };
  return Verdict(issue: issue, confidence: 1);
}
