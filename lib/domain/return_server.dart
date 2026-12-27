import 'package:equatable/equatable.dart';

import 'return_draft.dart';

class Receipt extends Equatable {
  const Receipt({required this.minutes, required this.fare});
  final int minutes;
  final int fare;

  @override
  List<Object?> get props => [minutes, fare];
}

class ConnectionLost implements Exception {}

abstract interface class ReturnServer {
  /// 요금은 서버가 정한다. 같은 [ReturnDraft.returnId]에는 같은 영수증을 준다.
  Future<Receipt> finish(ReturnDraft draft);
}
