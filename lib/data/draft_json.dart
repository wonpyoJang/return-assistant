import '../domain/return_draft.dart';
import '../domain/return_policy.dart';

/// 업데이트한 앱도 앞 버전이 남긴 기록을 읽어야 하므로 이름을 바꾸지 않는다.
Map<String, dynamic> draftToJson(ReturnDraft draft) => {
  'returnId': draft.returnId,
  'pressedAtMs': draft.pressedAt.millisecondsSinceEpoch,
  'step': draft.step.name,
  'retakes': draft.retakes,
  'photoId': draft.photoId,
  'review': draft.review?.name,
};

/// 다른 버전의 앱이 남긴 모르는 까닭. 반납은 이어 가고 확인 목록에 남긴다.
const _unknownReview = ReviewReason.noAnswer;

ReturnDraft draftFromJson(Map<String, dynamic> json) => ReturnDraft(
  returnId: json['returnId'] as String,
  pressedAt: DateTime.fromMillisecondsSinceEpoch(
    json['pressedAtMs'] as int,
    isUtc: true,
  ),
  step: DraftStep.values.byName(json['step'] as String),
  retakes: json['retakes'] as int,
  photoId: json['photoId'] as String?,
  review: switch (json['review']) {
    null => null,
    final name => ReviewReason.values.asNameMap()[name] ?? _unknownReview,
  },
);
