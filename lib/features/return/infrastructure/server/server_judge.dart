import 'dart:io';

import 'package:return_assistant/core/api_client.dart';
import 'package:return_assistant/core/result.dart';

import '../../domain/entity/parking_photo.dart';
import '../../domain/port/parking_judge.dart';
import '../../domain/value_object/server_answer.dart';
import '../dto/judge_dto.dart';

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
  Future<JudgeResult> judge(ParkingPhoto photo) async {
    onAnswer(null);
    final (result, answer) = await _judge(photo);
    onAnswer(answer);
    return result;
  }

  Future<(JudgeResult, ServerAnswer)> _judge(ParkingPhoto photo) async {
    final List<int> bytes;
    try {
      bytes = await File(photo.path ?? '').readAsBytes();
    } on FileSystemException {
      return _failed(Failure.noPhoto);
    }
    final reply = await _api.postBytesOnce(
      'judge',
      bytes,
      headers: {'X-Shot-Id': photo.id, 'X-Return-Id': ?photo.returnId},
      limit: answerLimit,
    );
    return switch (reply) {
      Ok(:final value) => _read(value),
      Failed(:final failure) => _failed(failure.problem),
    };
  }

  (JudgeResult, ServerAnswer) _failed(Failure problem) =>
      (Failed(problem), NoReply(problem));

  /// 약속과 다른 답은 [Failure.unreadable]로 바꾼다.
  (JudgeResult, ServerAnswer) _read(ApiReply reply) {
    final JudgeReplyDto dto;
    try {
      dto = JudgeReplyDto.fromJson(reply.body);
    } on FormatException catch (cause) {
      _api.log('POST judge: ${cause.message}');
      return _failed(Failure.unreadable);
    }
    final check = dto.check;
    if (check == null) {
      final error = dto.error ?? '${reply.status}';
      return (const Failed(Failure.failing), NotJudged(error));
    }
    return (
      Ok(check.toVerdict()),
      Judged(
        check.vehicle ? check.where : null,
        seconds: dto.seconds,
        shotId: dto.id,
      ),
    );
  }
}
