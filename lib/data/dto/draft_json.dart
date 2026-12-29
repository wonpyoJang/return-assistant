import 'dart:convert';

import '../../domain/return_draft.dart';
import '../../domain/return_policy.dart';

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

/// 읽을 수 없는 기록이면 [FormatException]을 던진다.
ReturnDraft draftFromJson(Map<String, dynamic> json) {
  if (json case {
    'returnId': final String returnId,
    'pressedAtMs': final int pressedAtMs,
    'step': final String stepName,
    'retakes': final int retakes,
  }) {
    final step = DraftStep.values.asNameMap()[stepName];
    final photoId = json['photoId'];
    if (step != null && photoId is String?) {
      return ReturnDraft(
        returnId: returnId,
        pressedAt: DateTime.fromMillisecondsSinceEpoch(
          pressedAtMs,
          isUtc: true,
        ),
        step: step,
        retakes: retakes,
        photoId: photoId,
        review: switch (json['review']) {
          null => null,
          final name => ReviewReason.values.asNameMap()[name] ?? _unknownReview,
        },
      );
    }
  }
  throw const FormatException('반납 기록의 항목이 빠졌거나 모양이 다르다');
}

String draftToText(ReturnDraft draft) => jsonEncode(draftToJson(draft));

/// 깨진 기록은 이어 갈 수 없으므로 없는 것으로 본다. 까닭은 [log]에 남긴다.
ReturnDraft? draftFromText(String? text, {required void Function(String) log}) {
  if (text == null) return null;
  try {
    return switch (jsonDecode(text)) {
      final Map<String, dynamic> json => draftFromJson(json),
      _ => throw const FormatException('반납 기록이 JSON 객체가 아니다'),
    };
  } on FormatException catch (cause) {
    log('이어 갈 반납 기록을 읽지 못함: ${cause.message}');
    return null;
  }
}
