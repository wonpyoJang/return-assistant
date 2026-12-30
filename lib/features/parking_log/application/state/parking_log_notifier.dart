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
  ParkingLogRepository get _repository =>
      ref.read(parkingLogRepositoryProvider);

  @override
  Future<ParkingLog?> build() => ref.watch(parkingLogRepositoryProvider).load();

  Future<bool> add(ParkingRecord record) {
    ref.read(latestParkingProvider.notifier).set(record.returnId);
    return _change(_repository.save(record));
  }

  Future<bool> correct(String returnId, Set<ParkingRule> broken) =>
      _change(_repository.correct(returnId, broken));

  Future<bool> remove(String returnId) => _change(_repository.remove(returnId));

  Future<void> reload() async {
    final ref = this.ref;
    final now = await _repository.load();
    if (ref.mounted) state = AsyncData(now);
  }

  /// 남은 것과 화면이 어긋나지 않게 바꾼 뒤에 다시 읽는다.
  Future<bool> _change(Future<bool> change) async {
    final ref = this.ref;
    final changed = await change;
    if (ref.mounted) await reload();
    return changed;
  }
}
