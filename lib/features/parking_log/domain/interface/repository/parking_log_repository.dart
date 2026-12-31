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

  /// 사진도 함께 지운다.
  Future<bool> remove(String returnId);

  /// [path]의 사진을 베껴 둔다. 기록보다 먼저 와도 된다.
  Future<bool> keepPhoto(String returnId, String path);

  /// 남긴 사진이 없거나 읽지 못하면 null이다.
  Future<List<int>?> photo(String returnId);
}
