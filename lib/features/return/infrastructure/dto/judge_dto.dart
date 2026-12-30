import '../../domain/value_object/verdict.dart';

/// 판정 서버가 보낸 답. 이름과 모양은 `tool/judge/api/judge.py`를 따른다.
/// 약속과 다르면 [FormatException]을 던진다.
class JudgeReplyDto {
  const JudgeReplyDto({this.check, this.seconds = 0, this.id, this.error});

  /// AI가 판정하지 못했으면 null이고, 까닭은 [error]에 있다.
  final JudgeCheckDto? check;
  final double seconds;

  /// 서버가 답하기 전에 사진 저장이 이미 실패했으면 null이다.
  final String? id;
  final String? error;

  factory JudgeReplyDto.fromJson(Map<String, dynamic> json) => switch ((
    json['check'],
    json['seconds'],
    json['id'],
  )) {
    (null, _, _) => JudgeReplyDto(error: json['error']?.toString()),
    (final Map<String, dynamic> check, final num seconds, final String? id) =>
      JudgeReplyDto(
        check: JudgeCheckDto.fromJson(check),
        seconds: seconds.toDouble(),
        id: id,
      ),
    _ => throw const FormatException('판정 서버의 답이 약속과 다르다'),
  };
}

/// AI가 채운 항목. `tool/judge/check.py`의 `Check`와 이름이 같다.
class JudgeCheckDto {
  const JudgeCheckDto({
    required this.vehicle,
    required this.visible,
    required this.where,
    required this.onTactile,
    required this.blocksCrosswalk,
    required this.onRoad,
    required this.fallen,
  });

  final bool vehicle;
  final bool visible;
  final String where;
  final bool onTactile;
  final bool blocksCrosswalk;
  final bool onRoad;
  final bool fallen;

  /// 항목이 하나라도 빠지면 「문제없음」으로 읽지 않으려고 실패한다.
  factory JudgeCheckDto.fromJson(Map<String, dynamic> json) => switch (json) {
    {
      'vehicle': final bool vehicle,
      'visible': final bool visible,
      'where': final String where,
      'on_tactile': final bool onTactile,
      'blocks_crosswalk': final bool blocksCrosswalk,
      'on_road': final bool onRoad,
      'fallen': final bool fallen,
    } =>
      JudgeCheckDto(
        vehicle: vehicle,
        visible: visible,
        where: where,
        onTactile: onTactile,
        blocksCrosswalk: blocksCrosswalk,
        onRoad: onRoad,
        fallen: fallen,
      ),
    _ => throw const FormatException('판정 항목이 빠졌거나 모양이 다르다'),
  };

  /// Gemini의 확신 점수는 틀릴 때도 높아서 받지 않는다.
  /// 잘 보이지 않는다고 하면 확신이 없는 것으로 본다.
  Verdict toVerdict() {
    if (!vehicle) {
      return const Verdict(issue: ParkingIssue.noVehicle, confidence: 1);
    }
    if (!visible) return const Verdict(confidence: 0);
    final issue = switch (this) {
      JudgeCheckDto(onTactile: true) => ParkingIssue.tactilePaving,
      JudgeCheckDto(blocksCrosswalk: true) => ParkingIssue.crosswalk,
      JudgeCheckDto(onRoad: true) => ParkingIssue.road,
      JudgeCheckDto(fallen: true) => ParkingIssue.fallen,
      _ => null,
    };
    return Verdict(issue: issue, confidence: 1);
  }
}
