import 'dart:io';

import '../domain/parking_judge.dart';
import '../domain/server_answer.dart';
import 'api_client.dart';

/// 우리 서버(tool/judge/api)를 거쳐 Gemini에 묻는다.
/// 앱에 API 키를 넣지 않으려고 서버를 거친다.
class ServerJudge implements ParkingJudge {
  ServerJudge(this._api, {required this.onAnswer});

  /// 이보다 늦은 답은 알리지 않으므로 기다리지 않는다.
  /// `CheckParking.lateLimit`과 같은 값이다.
  static const answerLimit = Duration(seconds: 30);

  final ApiClient _api;

  /// 판정에 쓰지 않는 문장과 걸린 시간까지 넘긴다. 새로 물을 때는 null이다.
  final void Function(ServerAnswer? answer) onAnswer;

  /// 판정이 실패해도 반납은 끝나므로 이용자에게 말하지 않는다. 대신 까닭을
  /// [onAnswer]와 로그에 남긴다.
  @override
  Future<Verdict> judge(ParkingPhoto photo) async {
    onAnswer(null);
    final path = photo.path;
    if (path == null) throw StateError('사진이 없다');
    try {
      final (:verdict, :answer) = _read(await _ask(photo, path));
      onAnswer(answer);
      return verdict ?? (throw const HttpException('판정 없음'));
    } on ApiException catch (failed) {
      onAnswer(NoReply(failed.problem));
      rethrow;
    } on FileSystemException catch (cause) {
      _api.log('사진을 읽지 못함: ${cause.osError?.message}');
      rethrow;
    }
  }

  Future<ApiReply> _ask(ParkingPhoto photo, String path) async =>
      _api.postBytesOnce(
        'judge',
        await File(path).readAsBytes(),
        headers: {'X-Shot-Id': photo.id, 'X-Return-Id': ?photo.returnId},
        limit: answerLimit,
      );

  /// 약속과 다른 답은 [ServerProblem.unreadable]로 바꾼다.
  ({Verdict? verdict, ServerAnswer answer}) _read(ApiReply reply) {
    final (:status, :body) = reply;
    final check = body['check'];
    if (check == null) {
      return (verdict: null, answer: NotJudged('${body['error'] ?? status}'));
    }
    try {
      final verdict = verdictFrom(check as Map<String, dynamic>);
      final answer = Judged(
        verdict.issue == ParkingIssue.noVehicle
            ? null
            : check['where'] as String,
        seconds: (body['seconds'] as num).toDouble(),
        shotId: body['id'] as String?,
      );
      return (verdict: verdict, answer: answer);
    } on Error catch (cause) {
      _api.log('판정의 답이 약속과 다름: $cause');
      throw ApiException(
        ServerProblem.unreadable,
        'judge',
        cause,
        status: status,
      );
    }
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
