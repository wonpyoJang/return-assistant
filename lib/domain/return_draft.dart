import 'package:equatable/equatable.dart';

import 'return_policy.dart';

enum DraftStep { shooting, sending }

/// 앱이 꺼져도 이어 갈 수 있도록 기기에 남기는 반납 기록.
class ReturnDraft extends Equatable {
  const ReturnDraft({
    required this.returnId,
    required this.pressedAt,
    this.step = DraftStep.shooting,
    this.retakes = 0,
    this.photoId,
    this.review,
  });

  factory ReturnDraft.fromJson(Map<String, dynamic> json) => ReturnDraft(
    returnId: json['returnId'] as String,
    pressedAt: DateTime.fromMillisecondsSinceEpoch(
      json['pressedAtMs'] as int,
      isUtc: true,
    ),
    step: DraftStep.values.byName(json['step'] as String),
    retakes: json['retakes'] as int,
    photoId: json['photoId'] as String?,
    review: switch (json['review']) {
      final String name => ReviewReason.values.byName(name),
      _ => null,
    },
  );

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

  Map<String, dynamic> toJson() => {
    'returnId': returnId,
    'pressedAtMs': pressedAt.millisecondsSinceEpoch,
    'step': step.name,
    'retakes': retakes,
    'photoId': photoId,
    'review': review?.name,
  };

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
