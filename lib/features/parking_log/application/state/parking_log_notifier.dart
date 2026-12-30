import 'dart:math';

import 'package:riverpod/riverpod.dart';

import '../../domain/entity/parking_log.dart';
import '../../domain/entity/parking_record.dart';
import '../../domain/interface/repository/parking_log_repository.dart';
import '../../domain/value_object/parking_rule.dart';
import '../parking_log_parts.dart';
import 'latest_parking_notifier.dart';

/// 읽지 못했으면 값이 null이다.
final parkingLogProvider =
    AsyncNotifierProvider<ParkingLogNotifier, ParkingLog?>(
      ParkingLogNotifier.new,
    );

class ParkingLogNotifier extends AsyncNotifier<ParkingLog?> {
  /// 한 번에 읽는 기록의 수.
  static const page = 20;

  ParkingLogRepository get _repository =>
      ref.read(parkingLogRepositoryProvider);

  @override
  Future<ParkingLog?> build() =>
      ref.watch(parkingLogRepositoryProvider).load(page);

  Future<bool> add(ParkingRecord record) {
    ref.read(latestParkingProvider.notifier).set(record.returnId);
    return _change(_repository.save(record));
  }

  Future<bool> correct(String returnId, Set<ParkingRule> broken) =>
      _change(_repository.correct(returnId, broken));

  Future<bool> remove(String returnId) => _change(_repository.remove(returnId));

  /// 이미 펼친 만큼 다시 읽어, 보던 자리가 사라지지 않게 한다.
  Future<void> reload() async {
    final ref = this.ref;
    final shown = state.value?.records.length ?? 0;
    final now = await _repository.load(max(page, shown));
    if (ref.mounted) state = AsyncData(now);
  }

  /// 더 오래된 기록을 잇는다. 돌려주는 값은 읽었는지다.
  Future<bool> more() async {
    final ref = this.ref;
    final log = state.value;
    if (log == null || !log.hasMore) return true;
    final longer = await _repository.more(log, page);
    if (!ref.mounted) return true;
    // 그 사이 기록이 바뀌었으면 옛 목록으로 덮지 않고 새 목록에 잇는다.
    if (!identical(state.value, log)) return more();
    if (longer == null) return false;
    state = AsyncData(longer);
    return true;
  }

  /// 남은 것과 화면이 어긋나지 않게 바꾼 뒤에 다시 읽는다.
  Future<bool> _change(Future<bool> change) async {
    final ref = this.ref;
    final changed = await change;
    if (ref.mounted) await reload();
    return changed;
  }
}
