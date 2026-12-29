import 'dart:async';
import 'dart:io';

import 'package:return_assistant/core/api_client.dart';
import 'package:return_assistant/core/result.dart';

import '../../domain/entity/return_draft.dart';
import '../../domain/port/answer_feedback.dart';
import '../../domain/port/return_server.dart';
import '../../domain/value_object/receipt.dart';
import '../../domain/value_object/server_answer.dart';

/// 판정이 맞았는지, 반납이 어떻게 끝났는지 우리 서버에 남긴다.
class ServerFeedback implements AnswerFeedback {
  ServerFeedback(this._api);

  final ApiClient _api;
  final _answers = StreamController<ServerAnswer?>.broadcast();

  @override
  Stream<ServerAnswer?> get answers => _answers.stream;

  void show(ServerAnswer? answer) => _answers.add(answer);

  @override
  Future<Failure?> connect() => _problem(() => _api.get('judge'));

  @override
  Future<bool> label(String shotId, {required bool right}) =>
      _note({'id': shotId, 'right': right});

  /// 다시 볼 사진을 고를 수 있게 반납이 어떻게 끝났는지 알린다.
  Future<bool> report(ReturnDraft draft) =>
      _note({'id': draft.photoId, 'result': draft.review?.name ?? 'passed'});

  Future<bool> _note(Map<String, Object?> note) async =>
      await _problem(() => _api.postJson('label', note)) == null;

  Future<Failure?> _problem(Future<ApiResult> Function() ask) async =>
      switch (await ask()) {
        Ok(value: (status: HttpStatus.ok, body: _)) => null,
        Ok(
          value: (
            status: HttpStatus.unauthorized || HttpStatus.forbidden,
            body: _,
          ),
        ) =>
          Failure.denied,
        Ok() => Failure.failing,
        Failed(:final failure) => failure.problem,
      };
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
