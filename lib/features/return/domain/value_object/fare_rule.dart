import 'dart:math';

import 'package:equatable/equatable.dart';

import 'receipt.dart';

/// 처음 몇 분을 정해진 금액에 타는 멤버십 혜택.
class FlatStart extends Equatable {
  const FlatStart({required this.minutes, required this.fare});
  final int minutes;
  final int fare;

  @override
  List<Object?> get props => [minutes, fare];
}

/// 예상 요금과 결제 요금이 같은 계산을 쓰게 한다. 금액은 서버가 정한다.
class FareRule extends Equatable {
  const FareRule({
    required this.unlock,
    required this.perMinute,
    this.flatStart,
  });

  static const maxMinutes = 24 * 60;

  final int unlock;
  final int perMinute;
  final FlatStart? flatStart;

  /// 1분이 안 되어도 1분, 남는 초는 올림이다.
  Receipt price(Duration ridden) {
    final minutes = (ridden.inSeconds / 60).ceil().clamp(1, maxMinutes);
    final full = unlock + perMinute * minutes;
    final fare = switch (flatStart) {
      final flat? => min(
        full,
        flat.fare + perMinute * max<int>(0, minutes - flat.minutes),
      ),
      null => full,
    };
    return Receipt(minutes: minutes, fare: fare, discount: full - fare);
  }

  @override
  List<Object?> get props => [unlock, perMinute, flatStart];
}
