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

/// 우리 서버의 답을 받지 못했다. 사진이 저장됐는지도 알 수 없다.
class NoReply extends ServerAnswer {
  const NoReply(this.problem);
  final ServerProblem problem;
}

enum ServerProblem {
  /// 서버에 닿지 못했다. 서버는 이 요청을 모른다.
  unreachable,

  /// 보내다가, 또는 답을 받다가 끊겼다. 서버가 받았을 수 있다.
  disconnected,

  /// 인증서를 믿을 수 없다. 다시 보내도 같다.
  insecure,

  /// 답은 왔지만 약속한 모양이 아니다.
  unreadable,

  timedOut,

  /// 앱이 통신을 닫았다.
  closed,

  /// 토큰이 맞지 않는다.
  denied,

  /// 서버가 다른 까닭으로 실패했다고 답했다.
  failing,
}

/// 시험하는 사람에게 서버의 상태와 AI의 답을 보이고 의견을 받는다.
abstract interface class AnswerFeedback {
  /// 새 사진을 보내 앞의 답을 치워야 하면 null이 온다.
  Stream<ServerAnswer?> get answers;

  /// 이어져 있으면 null이다. 잠든 서버를 깨우는 일도 겸한다.
  Future<ServerProblem?> connect();

  Future<bool> label(String shotId, {required bool right});
}
