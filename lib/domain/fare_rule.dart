import 'return_server.dart';

/// 예상 요금과 결제 요금이 같은 계산을 쓰게 한다. 금액은 서버가 정한다.
class FareRule {
  const FareRule({required this.unlock, required this.perMinute});

  static const maxMinutes = 24 * 60;

  final int unlock;
  final int perMinute;

  /// 1분이 안 되어도 1분, 남는 초는 올림이다.
  Receipt price(Duration ridden) {
    final minutes = (ridden.inSeconds / 60).ceil().clamp(1, maxMinutes);
    return Receipt(minutes: minutes, fare: unlock + perMinute * minutes);
  }
}
