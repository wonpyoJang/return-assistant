import 'dart:async';
import 'dart:io';

import 'package:return_assistant/core/result.dart';

import '../../domain/entity/parking_photo.dart';
import '../../domain/interface/port/parking_judge.dart';
import '../../domain/value_object/server_answer.dart';
import '../dto/judge_dto.dart';
import 'judge_client.dart';
import 'late_photos.dart';

/// 우리 서버를 거쳐 Gemini에 묻고, 답을 반납의 말로 옮긴다.
/// 앱에 API 키를 넣지 않으려고 서버를 거친다.
class ServerJudge implements ParkingJudge {
  ServerJudge(this._client, {required this.onAnswer, this.late});

  final JudgeClient _client;

  /// 판정에 쓰지 않는 문장과 걸린 시간까지 넘긴다. 새로 물을 때는 null이다.
  final void Function(ServerAnswer? answer) onAnswer;

  /// 서버에 닿지 못한 사진을 맡는다.
  final LatePhotos? late;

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
      Failed(:final failure) => _lost(photo, failure),
    };
  }

  (JudgeResult, ServerAnswer) _lost(ParkingPhoto photo, Failure why) {
    if (late case final late? when LatePhotos.neverArrived(why)) {
      unawaited(late.keep(photo));
    }
    return _failed(why);
  }

  (JudgeResult, ServerAnswer) _failed(Failure problem) =>
      (Failed(problem), NoReply(problem));

  (JudgeResult, ServerAnswer) _toAnswer(JudgeReplyDto dto) {
    if (dto.photo == null) {
      return const (Failed(Failure.failing), NotJudged());
    }
    return (
      Ok(dto.toVerdict()),
      Judged(dto.where, seconds: dto.seconds, photoId: dto.id),
    );
  }
}
