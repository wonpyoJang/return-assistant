import 'package:equatable/equatable.dart';

import 'return_draft.dart';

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

class ConnectionLost implements Exception {}

abstract interface class ReturnServer {
  /// 요금은 서버가 정한다. 같은 [ReturnDraft.returnId]에는 같은 영수증을 준다.
  Future<Receipt> finish(ReturnDraft draft);
}
