import 'dart:io';

import 'package:return_assistant/core/result.dart';

import '../../domain/entity/parking_photo.dart';
import '../../domain/interface/port/parking_judge.dart';
import '../../domain/value_object/server_answer.dart';
import '../dto/judge_dto.dart';
import 'judge_client.dart';

/// 우리 서버를 거쳐 Gemini에 묻고, 답을 반납의 말로 옮긴다.
/// 앱에 API 키를 넣지 않으려고 서버를 거친다.
class ServerJudge implements ParkingJudge {
  ServerJudge(this._client, {required this.onAnswer});

  final JudgeClient _client;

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
    final reply = await _client.judge(
      bytes,
      photoId: photo.id,
      returnId: photo.returnId,
    );
    return switch (reply) {
      Ok(:final value) => _toAnswer(value),
      Failed(:final failure) => _failed(failure),
    };
  }

  (JudgeResult, ServerAnswer) _failed(Failure problem) =>
      (Failed(problem), NoReply(problem));

  (JudgeResult, ServerAnswer) _toAnswer(JudgeReplyDto dto) {
    final check = dto.check;
    if (check == null) {
      return (const Failed(Failure.failing), NotJudged(dto.error ?? ''));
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
