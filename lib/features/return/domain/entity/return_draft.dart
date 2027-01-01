import 'package:equatable/equatable.dart';

import '../value_object/decision.dart';
import '../value_object/verdict.dart';

enum DraftStep { shooting, sending }

/// 끝내지 못한 반납. 앱이 꺼져도 이어 가도록 휴대폰에 둔다. 상태가 바뀌어도
/// [returnId]가 같으면 같은 반납이다.
class ReturnDraft extends Equatable {
  const ReturnDraft({
    required this.returnId,
    required this.pressedAt,
    this.step = DraftStep.shooting,
    this.retakes = 0,
    this.photoId,
    this.review,
    this.issues,
  });

  /// 반납을 누른 뒤 요금을 멈춰 두는 최대 시간.
  static const holdLimit = Duration(minutes: 3);

  /// 같은 반납을 여러 번 보내도 서버가 한 번으로 알아보게 하는 번호.
  final String returnId;
  final DateTime pressedAt;
  final DraftStep step;
  final int retakes;
  final String? photoId;
  final ReviewReason? review;

  /// 보낸 사진에서 확인된 문제. 확인하지 못했으면 null이다.
  final Set<ParkingIssue>? issues;

  bool get hasPhoto => review != ReviewReason.noPhoto;

  Duration holdLeft(DateTime now) => holdLimit - now.difference(pressedAt);

  bool holdExpired(DateTime now) => holdLeft(now) <= Duration.zero;

  ReturnDraft retaking() => ReturnDraft(
    returnId: returnId,
    pressedAt: pressedAt,
    retakes: retakes + 1,
  );

  ReturnDraft sending({
    required String photoId,
    ReviewReason? review,
    Set<ParkingIssue>? issues,
  }) => ReturnDraft(
    returnId: returnId,
    pressedAt: pressedAt,
    step: DraftStep.sending,
    retakes: retakes,
    photoId: photoId,
    review: review,
    issues: issues,
  );

  @override
  List<Object?> get props => [
    returnId,
    pressedAt,
    step,
    retakes,
    photoId,
    review,
    issues,
  ];
}
