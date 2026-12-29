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

  @override
  Future<Verdict> judge(ParkingPhoto photo) async {
    onAnswer(null);
    final path = photo.path;
    if (path == null) throw StateError('사진이 없다');
    final bytes = await File(path).readAsBytes();
    final (:status, :body) = await _api.postBytesOnce(
      'judge',
      bytes,
      headers: {'X-Shot-Id': photo.id, 'X-Return-Id': ?photo.returnId},
      limit: answerLimit,
    );
    final check = body['check'] as Map<String, dynamic>?;
    if (check == null) {
      onAnswer(NotJudged('${body['error']}'));
      throw HttpException('판정 없음 $status');
    }
    final verdict = verdictFrom(check);
    onAnswer(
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
