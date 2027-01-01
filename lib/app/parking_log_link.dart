import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/parking_log/application/parking_log_parts.dart';
import '../features/parking_log/application/state/parking_log_notifier.dart';
import '../features/parking_log/domain/entity/parking_record.dart';
import '../features/parking_log/domain/value_object/parking_rule.dart';
import '../features/return/domain/entity/return_draft.dart';
import '../features/return/domain/interface/port/return_log.dart';
import '../features/return/domain/value_object/receipt.dart';
import '../features/return/domain/value_object/verdict.dart';

/// 끝난 반납을 주차 기록에 남긴다. 두 기능은 서로를 모른다.
class ParkingLogLink implements ReturnLog {
  ParkingLogLink(this._ref);

  final Ref _ref;

  @override
  void keepPhoto(String returnId, String path) {
    if (!_ref.mounted) return;
    unawaited(
      _ref.read(parkingLogRepositoryProvider).keepPhoto(returnId, path),
    );
  }

  @override
  Future<List<int>?> photo(String returnId) async => _ref.mounted
      ? _ref.read(parkingLogRepositoryProvider).photo(returnId)
      : null;

  @override
  void add(ReturnDraft draft, Receipt receipt) => _keep(
    (log) => log.add(
      ParkingRecord(
        returnId: draft.returnId,
        parkedAt: draft.pressedAt,
        minutes: receipt.minutes,
        fare: receipt.fare,
        broken: switch (draft.issues) {
          null => null,
          final issues => _broken(issues),
        },
      ),
    ),
  );

  @override
  void correct(String returnId, Set<ParkingIssue> issues) {
    if (_broken(issues) case final broken?) {
      _keep((log) => log.correct(returnId, broken));
    }
  }

  /// 앱이 꺼지는 중에 온 답은 남길 곳이 없다.
  void _keep(Future<bool> Function(ParkingLogNotifier log) change) {
    if (!_ref.mounted) return;
    unawaited(change(_ref.read(parkingLogProvider.notifier)));
  }

  /// 앱이 모르는 문제가 섞이면 얼마나 깎을지 알 수 없어 null이다.
  static Set<ParkingRule>? _broken(Set<ParkingIssue> issues) {
    final rules = {for (final issue in issues) ?_rule(issue)};
    return rules.length == issues.length ? rules : null;
  }

  static ParkingRule? _rule(ParkingIssue issue) => switch (issue) {
    ParkingIssue.tactilePaving => ParkingRule.tactilePaving,
    ParkingIssue.crosswalk => ParkingRule.crosswalk,
    ParkingIssue.road => ParkingRule.road,
    ParkingIssue.fallen => ParkingRule.upright,
    ParkingIssue.otherPlace ||
    ParkingIssue.otherPosture ||
    ParkingIssue.noVehicle ||
    ParkingIssue.otherPhoto => null,
  };
}
