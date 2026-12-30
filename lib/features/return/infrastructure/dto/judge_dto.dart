import '../../domain/value_object/verdict.dart';

/// 판정 서버가 보낸 답. 모양은 `tool/judge/README.md`의 「앱에 보내는 답」을
/// 따른다. 약속과 다르면 [FormatException]을 던진다.
class JudgeReplyDto {
  const JudgeReplyDto({
    this.photo,
    this.where,
    this.issues = const [],
    this.seconds = 0,
    this.id,
    this.error,
  });

  /// AI가 판정하지 못했으면 null이고, 까닭은 [error]에 있다.
  final PhotoSight? photo;

  /// 기기가 닿은 바닥. 기기가 없으면 null이다.
  final String? where;
  final List<JudgeIssueDto> issues;
  final double seconds;

  /// 서버가 답하기 전에 사진 저장이 이미 실패했으면 null이다.
  final String? id;
  final String? error;

  factory JudgeReplyDto.fromJson(Map<String, dynamic> json) => switch (json) {
    // 옛 서버는 판정하고도 photo를 보내지 않는다. check까지 비어야 판정하지
    // 못한 것이다.
    _ when json['photo'] == null && json['check'] == null => JudgeReplyDto(
      error: json['error']?.toString(),
    ),
    {
      'version': 2,
      'photo': final String photo,
      'where': final String? where,
      'issues': final List<dynamic> issues,
      'seconds': final num seconds,
      'id': final String? id,
    } =>
      JudgeReplyDto(
        photo: _named(PhotoSight.values, photo),
        where: where,
        issues: [for (final issue in issues) JudgeIssueDto.fromJson(issue)],
        seconds: seconds.toDouble(),
        id: id,
      ),
    _ => throw const FormatException('판정 서버의 답이 약속과 다르다'),
  };

  /// Gemini의 확신 점수는 틀릴 때도 높아서 받지 않는다.
  /// 잘 보이지 않는다고 하면 확신이 없는 것으로 본다.
  Verdict toVerdict() => photo == PhotoSight.clear
      ? Verdict(
          issues: {
            for (final issue in issues)
              if (issue.advised) issue.toIssue(),
          },
          watched: issues.any((issue) => !issue.advised),
          confidence: 1,
        )
      : const Verdict(confidence: 0);
}

/// 사진이 판정할 만큼 잘 보였는지.
enum PhotoSight { clear, unclear }

class JudgeIssueDto {
  const JudgeIssueDto({
    required this.code,
    required this.family,
    required this.advised,
  });

  final String code;
  final IssueFamily family;

  /// 거짓이면 서버가 재 보는 중인 문제라 이용자에게 알리지 않는다.
  final bool advised;

  factory JudgeIssueDto.fromJson(Object? json) => switch (json) {
    {
      'code': final String code,
      'family': final String family,
      'stage': final String stage,
    } =>
      JudgeIssueDto(
        code: code,
        family: _named(IssueFamily.values, family),
        advised: stage == 'advise',
      ),
    _ => throw const FormatException('문제의 항목이 빠졌거나 모양이 다르다'),
  };

  ParkingIssue toIssue() => ParkingIssue.of(code, family);
}

T _named<T extends Enum>(List<T> values, String name) =>
    values.asNameMap()[name] ?? (throw FormatException('모르는 이름', name));
