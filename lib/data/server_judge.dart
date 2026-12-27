import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../domain/parking_judge.dart';

/// 같은 와이파이의 맥(tool/judge/phone.py)을 거쳐 Gemini에 묻는다.
/// 앱에 API 키를 넣지 않으려고 맥을 거친다.
class MacJudge implements ParkingJudge {
  MacJudge(this.base);

  final Uri base;
  final lastAnswer = ValueNotifier<String?>(null);
  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 3);

  Future<bool> reachable() async {
    try {
      final request = await _client.getUrl(base);
      final response = await request.close();
      await response.drain<void>();
      return response.statusCode == HttpStatus.ok;
    } on IOException {
      return false;
    }
  }

  @override
  Future<Verdict> judge(ParkingPhoto photo) async {
    lastAnswer.value = null;
    final path = photo.path;
    if (path == null) throw StateError('사진이 없다');
    final bytes = await File(path).readAsBytes();
    final request = await _client.postUrl(base.resolve('judge'));
    request
      ..contentLength = bytes.length
      ..add(bytes);
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    final body = jsonDecode(text) as Map<String, dynamic>;
    final check = body['check'] as Map<String, dynamic>?;
    if (check == null) {
      lastAnswer.value = '답 없음 (${body['error']})';
      throw HttpException('판정 없음 ${response.statusCode}');
    }
    lastAnswer.value = '${check['where']} (${body['seconds']}초)';
    return verdictFrom(check);
  }

  void close() {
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
