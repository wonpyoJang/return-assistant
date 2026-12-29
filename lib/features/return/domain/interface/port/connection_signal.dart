/// 끊겼던 통신이 돌아온 때를 알려 준다.
///
/// 다시 보내기를 앞당기는 데만 쓴다. 오지 않거나 틀려도 반납은 끝나야 한다.
abstract interface class ConnectionSignal {
  Stream<void> get restored;
}
