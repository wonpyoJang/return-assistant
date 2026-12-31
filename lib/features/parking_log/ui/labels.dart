import 'package:return_assistant/l10n/generated/app_localizations.dart';

import '../domain/entity/parking_record.dart';
import '../domain/value_object/parking_rule.dart';

export 'package:return_assistant/l10n/generated/app_localizations.dart';

/// 도메인의 값을 이용자가 읽는 말로 바꾼다. 시각은 휴대폰의 시간대로 보인다.
extension Labels on AppLocalizations {
  String parkingScore(int? score) =>
      score == null ? parkingNoScore : parkingPoints(score);

  String parkingRule(ParkingRule rule) => switch (rule) {
    ParkingRule.tactilePaving => parkingRuleTactile,
    ParkingRule.crosswalk => parkingRuleCrosswalk,
    ParkingRule.road => parkingRuleRoad,
    ParkingRule.upright => parkingRuleUpright,
  };

  String parkingTip(ParkingRule rule) => switch (rule) {
    ParkingRule.tactilePaving => parkingTipTactile,
    ParkingRule.crosswalk => parkingTipCrosswalk,
    ParkingRule.road => parkingTipRoad,
    ParkingRule.upright => parkingTipUpright,
  };

  /// 규칙마다 얼마나 깎였는지.
  String parkingLosses(Set<ParkingRule> broken) => [
    for (final rule in ParkingRule.values)
      if (broken.contains(rule)) parkingLoss(_spot(rule), rule.points),
  ].join(', ');

  String _spot(ParkingRule rule) => switch (rule) {
    ParkingRule.tactilePaving => spotTactile,
    ParkingRule.crosswalk => spotCrosswalk,
    ParkingRule.road => spotRoad,
    ParkingRule.upright => spotFallen,
  };

  String _broke(ParkingRule rule) => switch (rule) {
    ParkingRule.tactilePaving => parkingBrokeTactile,
    ParkingRule.crosswalk => parkingBrokeCrosswalk,
    ParkingRule.road => parkingBrokeRoad,
    ParkingRule.upright => parkingBrokeUpright,
  };

  /// 어긴 규칙이 여럿이면 점수가 큰 것을 앞세운다.
  String parkingSummary(Set<ParkingRule>? broken) {
    if (broken == null) return parkingUnchecked;
    final rules = ParkingRule.values.where(broken.contains).toList();
    return switch (rules) {
      [] => parkingKeptAll,
      [final only] => _broke(only),
      [final first, ...final rest] => parkingAndMore(
        _broke(first),
        rest.length,
      ),
    };
  }

  String parkingWhen(DateTime parkedAt, {required DateTime now}) {
    final at = parkedAt.toLocal();
    final today = now.toLocal();
    return switch (_day(today).difference(_day(at)).inDays) {
      0 => parkingToday(at),
      1 => parkingYesterday(at),
      _ when at.year == today.year => parkingOnDay(at, at),
      _ => parkingOnDate(at, at),
    };
  }

  String parkingTitle(DateTime parkedAt, {required DateTime now}) {
    final at = parkedAt.toLocal();
    return at.year == now.toLocal().year
        ? parkingDayTitle(at)
        : parkingDateTitle(at);
  }

  String parkingRideOf(ParkingRecord record) =>
      parkingRide(record.parkedAt.toLocal(), record.minutes, fare(record.fare));

  /// 서머타임에도 하루가 늘 24시간인 날짜끼리 뺀다.
  static DateTime _day(DateTime at) => DateTime.utc(at.year, at.month, at.day);
}
