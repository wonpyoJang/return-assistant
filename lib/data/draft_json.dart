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
    final String name => ReviewReason.values.byName(name),
    _ => null,
  },
);
