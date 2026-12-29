import 'package:equatable/equatable.dart';

import 'return_policy.dart';

enum DraftStep { shooting, sending }

/// 앱이 꺼져도 이어 갈 수 있도록 기기에 남기는 반납 기록. 상태가 바뀌어도
/// [returnId]가 같으면 같은 반납이다.
class ReturnDraft extends Equatable {
  const ReturnDraft({
    required this.returnId,
    required this.pressedAt,
    this.step = DraftStep.shooting,
    this.retakes = 0,
    this.photoId,
    this.review,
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

  Duration holdLeft(DateTime now) => holdLimit - now.difference(pressedAt);

  ReturnDraft retaking() => ReturnDraft(
    returnId: returnId,
    pressedAt: pressedAt,
    retakes: retakes + 1,
  );

  ReturnDraft sending({required String photoId, ReviewReason? review}) =>
      ReturnDraft(
        returnId: returnId,
        pressedAt: pressedAt,
        step: DraftStep.sending,
        retakes: retakes,
        photoId: photoId,
        review: review,
      );

  @override
  List<Object?> get props => [
    returnId,
    pressedAt,
    step,
    retakes,
    photoId,
    review,
  ];
}

abstract interface class DraftStore {
  Future<ReturnDraft?> load();
  Future<void> save(ReturnDraft draft);
  Future<void> clear();
}
