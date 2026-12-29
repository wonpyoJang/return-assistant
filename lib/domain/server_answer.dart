/// AI가 맞았는지 이용자에게 되물을 때 보여 주는 답.
/// [shotId]가 없으면 서버가 사진을 저장하지 못한 것이다.
sealed class ServerAnswer {
  const ServerAnswer({this.shotId});
  final String? shotId;
}

/// [where]는 기기가 어디에 있는지 AI가 쓴 문장이다. 기기가 없으면 비운다.
class Judged extends ServerAnswer {
  const Judged(this.where, {required this.seconds, super.shotId});
  final String? where;
  final double seconds;
}

class NotJudged extends ServerAnswer {
  const NotJudged(this.error);
  final String error;
}

/// 시험하는 사람에게 서버의 상태와 AI의 답을 보이고 의견을 받는다.
abstract interface class AnswerFeedback {
  /// 새 사진을 보내 앞의 답을 치워야 하면 null이 온다.
  Stream<ServerAnswer?> get answers;

  /// 잠든 서버를 깨우는 일도 겸한다.
  Future<bool> reachable();

  Future<bool> label(String shotId, {required bool right});
}
