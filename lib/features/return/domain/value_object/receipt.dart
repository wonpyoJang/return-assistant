import 'package:equatable/equatable.dart';

class Receipt extends Equatable {
  const Receipt({required this.minutes, required this.fare, this.discount = 0});

  final int minutes;

  /// 할인을 뺀, 실제로 내는 금액.
  final int fare;
  final int discount;

  int get fullFare => fare + discount;

  @override
  List<Object?> get props => [minutes, fare, discount];
}
