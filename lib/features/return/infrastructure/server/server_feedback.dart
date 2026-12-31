import 'dart:async';

import 'package:return_assistant/core/result.dart';

import '../../domain/entity/return_draft.dart';
import '../../domain/interface/port/answer_feedback.dart';
import '../../domain/interface/port/return_server.dart';
import '../../domain/value_object/server_answer.dart';
import 'judge_client.dart';

/// 판정이 맞았는지, 반납이 어떻게 끝났는지 우리 서버에 남긴다.
class ServerFeedback implements AnswerFeedback {
  ServerFeedback(this._client);

  final JudgeClient _client;
  final _answers = StreamController<ServerAnswer?>.broadcast();

  @override
  Stream<ServerAnswer?> get answers => _answers.stream;

  void show(ServerAnswer? answer) => _answers.add(answer);

  @override
  Future<Failure?> connect() => _client.connect();

  @override
  Future<bool> saveOpinion(String photoId, {required bool right}) async =>
      await _client.saveOpinion(photoId, right: right) == null;

  /// 다시 볼 사진을 고를 수 있게 반납이 어떻게 끝났는지 알린다.
  Future<bool> report(ReturnDraft draft) async {
    final photoId = draft.photoId;
    if (photoId == null) return false;
    final result = draft.review?.name ?? 'passed';
    return await _client.saveResult(photoId, result) == null;
  }
}

/// 반납을 끝낸 뒤 결과를 알린다. 알리지 못해도 반납은 그대로 끝난다.
class ReportingServer implements ReturnServer {
  ReportingServer(this.server, this.feedback);

  final ReturnServer server;
  final ServerFeedback feedback;

  @override
  Future<ReturnResult> finish(ReturnDraft draft) async {
    final result = await server.finish(draft);
    if (result is Ok) unawaited(feedback.report(draft));
    return result;
  }
}
