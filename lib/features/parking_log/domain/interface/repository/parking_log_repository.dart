import '../../entity/parking_log.dart';
import '../../entity/parking_record.dart';
import '../../value_object/parking_rule.dart';

/// 바꾸는 일은 부른 차례대로 끝난다. 돌려주는 값은 성공했는지다.
abstract interface class ParkingLogRepository {
  /// 새 기록부터 [count]개까지 읽는다. 읽지 못하면 null이다. 기록이 없는 것과
  /// 다르다.
  Future<ParkingLog?> load(int count);

  /// [log] 뒤에 더 오래된 기록을 [count]개까지 잇는다. 읽지 못하면 null이다.
  Future<ParkingLog?> more(ParkingLog log, int count);

  /// 번호가 같은 기록이 있으면 바꾼다.
  Future<bool> save(ParkingRecord record);

  /// 이용자가 그 사이 지운 기록이면 되살리지 않는다.
  Future<bool> correct(String returnId, Set<ParkingRule> broken);

  Future<bool> remove(String returnId);
}
