import 'package:return_assistant/core/result.dart';

import '../../value_object/server_answer.dart';

/// 이용자에게 서버의 상태와 AI의 답을 보이고 의견을 받는다.
abstract interface class AnswerFeedback {
  /// 새 사진을 보내 앞의 답을 치워야 하면 null이 온다.
  Stream<ServerAnswer?> get answers;

  /// 이어져 있으면 null이다. 잠든 서버를 깨우는 일도 겸한다.
  Future<Failure?> connect();

  Future<bool> saveOpinion(String photoId, {required bool right});
}
