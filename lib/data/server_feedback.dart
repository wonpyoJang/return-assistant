import 'dart:async';
import 'dart:io';

import '../domain/return_draft.dart';
import '../domain/return_server.dart';
import '../domain/server_answer.dart';
import 'api_client.dart';

/// 판정이 맞았는지, 반납이 어떻게 끝났는지 우리 서버에 남긴다.
class ServerFeedback implements AnswerFeedback {
  ServerFeedback(this._api);

  final ApiClient _api;
  final _answers = StreamController<ServerAnswer?>.broadcast();

  @override
  Stream<ServerAnswer?> get answers => _answers.stream;

  void show(ServerAnswer? answer) => _answers.add(answer);

  @override
  Future<ServerProblem?> connect() => _problem(() => _api.get('judge'));

  @override
  Future<bool> label(String shotId, {required bool right}) =>
      _note({'id': shotId, 'right': right});

  /// 다시 볼 사진을 고를 수 있게 반납이 어떻게 끝났는지 알린다.
  Future<bool> report(ReturnDraft draft) =>
      _note({'id': draft.photoId, 'result': draft.review?.name ?? 'passed'});

  Future<bool> _note(Map<String, Object?> note) async =>
      await _problem(() => _api.postJson('label', note)) == null;

  Future<ServerProblem?> _problem(Future<ApiReply> Function() ask) async {
    try {
      final (:status, body: _) = await ask();
      return switch (status) {
        HttpStatus.ok => null,
        HttpStatus.unauthorized || HttpStatus.forbidden => ServerProblem.denied,
        _ => ServerProblem.failing,
      };
    } on ApiException catch (failed) {
      return failed.problem;
    }
  }
}

/// 반납을 끝낸 뒤 결과를 알린다. 알리지 못해도 반납은 그대로 끝난다.
class ReportingServer implements ReturnServer {
  ReportingServer(this.server, this.feedback);

  final ReturnServer server;
  final ServerFeedback feedback;

  @override
  Future<Receipt> finish(ReturnDraft draft) async {
    final receipt = await server.finish(draft);
    unawaited(feedback.report(draft));
    return receipt;
  }
}
