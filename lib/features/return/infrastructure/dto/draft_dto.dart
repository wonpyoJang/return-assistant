import '../../domain/entity/return_draft.dart';
import '../../domain/value_object/decision.dart';
import '../../domain/value_object/verdict.dart';

/// 휴대폰에 두는 끝내지 못한 반납. 앱을 배포한 뒤에 이름을 바꾸면 업데이트한
/// 사람의 반납을 잃는다. 약속과 다르면 [FormatException]을 던진다.
class DraftDto {
  const DraftDto({
    required this.returnId,
    required this.pressedAtMs,
    required this.step,
    required this.retakes,
    this.photoId,
    this.review,
    this.issues,
  });

  DraftDto.of(ReturnDraft draft)
    : returnId = draft.returnId,
      pressedAtMs = draft.pressedAt.millisecondsSinceEpoch,
      step = draft.step,
      retakes = draft.retakes,
      photoId = draft.photoId,
      review = draft.review?.name,
      issues = draft.issues?.map((issue) => issue.name).toList();

  final String returnId;
  final int pressedAtMs;
  final DraftStep step;
  final int retakes;
  final String? photoId;
  final String? review;

  /// 이 항목이 없던 때에 남긴 기록도 읽어야 해서 빠져도 된다.
  final List<Object?>? issues;

  factory DraftDto.fromJson(Map<String, dynamic> json) => switch (json) {
    {
      'return_id': final String returnId,
      'pressed_at_ms': final int pressedAtMs,
      'step': final String step,
      'retakes': final int retakes,
      'photo_id': final String? photoId,
      'review': final String? review,
    } =>
      DraftDto(
        returnId: returnId,
        pressedAtMs: pressedAtMs,
        step:
            DraftStep.values.asNameMap()[step] ??
            (throw const FormatException('모르는 반납 단계')),
        retakes: retakes,
        photoId: photoId,
        review: review,
        issues: switch (json['issues']) {
          final List<Object?> names => names,
          _ => null,
        },
      ),
    _ => throw const FormatException('끝내지 못한 반납의 항목이 빠졌거나 모양이 다르다'),
  };

  Map<String, dynamic> toJson() => {
    'return_id': returnId,
    'pressed_at_ms': pressedAtMs,
    'step': step.name,
    'retakes': retakes,
    'photo_id': photoId,
    'review': review,
    'issues': issues,
  };

  ReturnDraft toDraft() => ReturnDraft(
    returnId: returnId,
    pressedAt: DateTime.fromMillisecondsSinceEpoch(pressedAtMs, isUtc: true),
    step: step,
    retakes: retakes,
    photoId: photoId,
    // 모르는 까닭을 비워 두면 문제없이 끝난 반납으로 잘못 남는다.
    review: review == null
        ? null
        : ReviewReason.values.asNameMap()[review] ?? ReviewReason.noAnswer,
    issues: _knownIssues(),
  );

  /// 모르는 문제를 빼고 읽으면 점수가 실제보다 높아진다.
  Set<ParkingIssue>? _knownIssues() {
    final known = {
      for (final name in issues ?? const [])
        ?ParkingIssue.values.asNameMap()[name],
    };
    return known.length == issues?.length ? known : null;
  }
}
