/// 예상한 실패를 예외 대신 값으로 돌려준다. 코드가 틀린 것은 담지 않는다.
sealed class Result<T, F> {
  const Result();
}

final class Ok<T, F> extends Result<T, F> {
  const Ok(this.value);
  final T value;
}

final class Failed<T, F> extends Result<T, F> {
  const Failed(this.failure);
  final F failure;
}

/// AI의 판정이나 우리 서버의 답을 받지 못한 까닭.
enum Failure {
  /// 보낼 사진을 읽지 못했다.
  noPhoto,

  /// 서버에 닿지 못했다. 서버는 이 요청을 모른다.
  unreachable,

  /// 보내다가, 또는 답을 받다가 끊겼다. 서버가 받았을 수 있다.
  disconnected,

  /// 인증서를 믿을 수 없다. 재시도해도 같다.
  insecure,

  /// 답은 왔지만 약속한 모양이 아니다.
  unreadable,

  timedOut,

  /// 앱이 통신을 닫았다.
  closed,

  /// 토큰이 맞지 않는다.
  denied,

  /// 같은 요청을 아직 처리하는 중이다. 잠시 뒤 재시도한다.
  inProgress,

  /// 같은 번호로 다른 내용을 이미 받았다. 재시도해도 같다.
  conflict,

  /// 서버가 다른 까닭으로 실패했다고 답했다.
  failing;

  /// 서버가 같은 요청에 또 같은 답을 할 실패.
  bool get isLasting => this == denied || this == conflict;
}
