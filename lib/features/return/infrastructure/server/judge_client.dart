import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:return_assistant/core/api_client.dart';
import 'package:return_assistant/core/result.dart';

import '../dto/judge_dto.dart';
import '../dto/notice_dto.dart';

/// 판정 서버(`tool/judge/api`)의 주소와 주고받는 모양을 아는 단 한 곳.
/// 받은 답이 반납에 무슨 뜻인지는 호출하는 쪽이 정한다.
class JudgeClient {
  JudgeClient(this._api);

  /// 이보다 늦은 답은 알리지 않으므로 기다리지 않는다.
  /// `CheckParking.lateLimit`과 같은 값이다.
  static const answerLimit = Duration(seconds: 30);

  /// 서버는 답을 기다렸다가 답하므로 그보다 먼저 끊지 않는다.
  static const noticeLimit = Duration(seconds: 35);

  final ApiClient _api;

  /// 서버를 미리 깨운다. 문제가 없으면 null이다.
  Future<Failure?> connect() async => _problem(await _api.get('judge'));

  Future<Result<JudgeReplyDto, Failure>> judge(
    List<int> photo, {
    required String photoId,
    String? returnId,
  }) async {
    final reply = await _api.postBytesOnce(
      'judge',
      photo,
      headers: {
        'X-Shot-Id': photoId,
        'X-Return-Id': ?returnId,
        'X-Sent-At': '${clock.now().millisecondsSinceEpoch}',
      },
      limit: answerLimit,
    );
    return switch (reply) {
      Ok(:final value) => _read(value),
      Failed(:final failure) => Failed(failure.problem),
    };
  }

  Future<Failure?> saveOpinion(String photoId, {required bool right}) =>
      _label({'id': photoId, 'right': right});

  Future<Failure?> saveResult(String photoId, String result) =>
      _label({'id': photoId, 'result': result});

  /// 늦은 답을 푸시로 알려 달라고 맡긴다.
  Future<Failure?> askNotice(NoticeRequestDto request) async => _problem(
    await _api.postBytesOnce(
      'notice',
      utf8.encode(jsonEncode(request.toJson())),
      limit: noticeLimit,
    ),
  );

  Future<Failure?> _label(Map<String, Object?> note) async =>
      _problem(await _api.postJson('label', note));

  /// 약속과 다른 답은 [Failure.unreadable]로 바꾼다.
  Result<JudgeReplyDto, Failure> _read(ApiReply reply) {
    try {
      final dto = JudgeReplyDto.fromJson(reply.body);
      if (dto.photo == null) {
        _api.log('POST judge: 판정 없음 (${dto.error ?? reply.status})');
      }
      return Ok(dto);
    } on FormatException catch (cause) {
      _api.log('POST judge: ${cause.message}');
      return const Failed(Failure.unreadable);
    }
  }

  static Failure? _problem(ApiResult result) => switch (result) {
    Ok(value: (status: HttpStatus.ok, body: _)) => null,
    Ok(
      value: (status: HttpStatus.unauthorized || HttpStatus.forbidden, body: _),
    ) =>
      Failure.denied,
    Ok() => Failure.failing,
    Failed(:final failure) => failure.problem,
  };
}
