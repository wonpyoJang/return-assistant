import 'package:equatable/equatable.dart';

import '../value_object/fault_part.dart';

/// 이용자가 쓰는 고장 신고. 고른 곳이 바뀌어도 [id]가 같으면 같은 신고다.
class FaultReport extends Equatable {
  const FaultReport(this.id, {this.parts = const {}});

  /// 같은 신고를 여러 번 보내도 서버가 한 번으로 알아보게 하는 번호.
  final String id;
  final Set<FaultPart> parts;

  bool get canSend => parts.isNotEmpty;

  /// 주행을 끝내라고 권한다. 끝낼지는 이용자가 정한다.
  bool get shouldStopRiding => parts.any((part) => part.unsafe);

  FaultReport toggle(FaultPart part) => FaultReport(
    id,
    parts: parts.contains(part) ? parts.difference({part}) : {...parts, part},
  );

  @override
  List<Object?> get props => [id, parts];
}
