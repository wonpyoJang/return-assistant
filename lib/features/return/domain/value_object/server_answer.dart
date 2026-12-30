import 'package:equatable/equatable.dart';
import 'package:return_assistant/core/result.dart';

/// AI가 맞았는지 이용자에게 되물을 때 보여 주는 답.
/// [shotId]가 없으면 서버가 답하기 전에 사진 저장이 실패한 것이다.
sealed class ServerAnswer extends Equatable {
  const ServerAnswer({this.shotId});
  final String? shotId;
}

/// [where]는 기기가 어디에 있는지 AI가 쓴 문장이다. 기기가 없으면 비운다.
class Judged extends ServerAnswer {
  const Judged(this.where, {required this.seconds, super.shotId});
  final String? where;
  final double seconds;

  @override
  List<Object?> get props => [where, seconds, shotId];
}

class NotJudged extends ServerAnswer {
  const NotJudged(this.error);
  final String error;

  @override
  List<Object?> get props => [error, shotId];
}

/// 우리 서버의 답을 받지 못했다. 사진이 저장됐는지도 알 수 없다.
class NoReply extends ServerAnswer {
  const NoReply(this.problem);
  final Failure problem;

  @override
  List<Object?> get props => [problem, shotId];
}
