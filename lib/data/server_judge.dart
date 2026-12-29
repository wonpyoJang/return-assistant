import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../domain/parking_judge.dart';
import '../domain/return_draft.dart';
import '../domain/return_server.dart';
import '../domain/server_answer.dart';
import 'api_client.dart';

/// 우리 서버(tool/judge/api)를 거쳐 Gemini에 묻는다.
/// 앱에 API 키를 넣지 않으려고 서버를 거친다.
class ServerJudge implements ParkingJudge {
  ServerJudge(this._api);

  final ApiClient _api;
  final lastAnswer = ValueNotifier<ServerAnswer?>(null);
  bool _closed = false;

  /// 잠든 서버를 깨우는 일도 겸한다.
  Future<bool> reachable() async {
    try {
      final (:status, body: _) = await _api.get('judge');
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
    final (:status, :body) = await _api.postBytes(
      'judge',
      bytes,
      headers: {'X-Shot-Id': photo.id, 'X-Return-Id': ?photo.returnId},
    );
    final check = body['check'] as Map<String, dynamic>?;
    if (check == null) {
      _show(NotJudged('${body['error']}'));
      throw HttpException('판정 없음 $status');
    }
    final verdict = verdictFrom(check);
    _show(
      Judged(
        verdict.issue == ParkingIssue.noVehicle
            ? null
            : check['where'] as String,
        seconds: (body['seconds'] as num).toDouble(),
        shotId: body['id'] as String?,
      ),
    );
    return verdict;
  }

  Future<bool> label(String shotId, {required bool right}) =>
      _note({'id': shotId, 'right': right});

  /// 운영팀이 볼 사진을 고를 수 있게 반납이 어떻게 끝났는지 알린다.
  Future<bool> report(ReturnDraft draft) =>
      _note({'id': draft.photoId, 'result': draft.review?.name ?? 'passed'});

  Future<bool> _note(Map<String, Object?> note) async {
    if (_closed) return false;
    try {
      final (:status, body: _) = await _api.postJson('label', note);
      return status == HttpStatus.ok;
    } on Exception {
      return false;
    }
  }

  /// 4초를 넘겨 화면이 닫힌 뒤에 답이 올 수 있다.
  void _show(ServerAnswer answer) {
    if (!_closed) lastAnswer.value = answer;
  }

  void close() {
    _closed = true;
    _api.close();
    lastAnswer.dispose();
  }
}

/// 반납을 끝낸 뒤 결과를 알린다. 알리지 못해도 반납은 그대로 끝난다.
class ReportingServer implements ReturnServer {
  ReportingServer(this.server, this.judge);

  final ReturnServer server;
  final ServerJudge judge;

  @override
  Future<Receipt> finish(ReturnDraft draft) async {
    final receipt = await server.finish(draft);
    unawaited(judge.report(draft));
    return receipt;
  }
}

/// Gemini의 확신 점수는 틀릴 때도 높아서 받지 않는다.
/// 잘 보이지 않는다고 하면 확신이 없는 것으로 본다.
/// 항목이 하나라도 빠지면 「문제없음」으로 읽지 않으려고 실패한다.
Verdict verdictFrom(Map<String, dynamic> check) {
  final {
    'vehicle': bool vehicle,
    'visible': bool visible,
    'on_tactile': bool _,
    'blocks_crosswalk': bool _,
    'on_road': bool _,
    'fallen': bool _,
  } = check;
  if (!vehicle) {
    return const Verdict(issue: ParkingIssue.noVehicle, confidence: 1);
  }
  if (!visible) return const Verdict(confidence: 0);
  final issue = switch (check) {
    {'on_tactile': true} => ParkingIssue.tactilePaving,
    {'blocks_crosswalk': true} => ParkingIssue.crosswalk,
    {'on_road': true} => ParkingIssue.road,
    {'fallen': true} => ParkingIssue.fallen,
    _ => null,
  };
  return Verdict(issue: issue, confidence: 1);
}
