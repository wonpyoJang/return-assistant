import 'package:return_assistant/core/result.dart';

import '../../domain/entity/bike.dart';
import '../../domain/interface/port/bike_server.dart';
import '../../domain/value_object/bike_number.dart';

/// 대여 서버가 없어 번호로 답을 정한다. 0으로 끝나면 빌릴 수 없는 자전거다.
class FakeBikeServer implements BikeServer {
  FakeBikeServer({required this.farePerMinute, this.isOffline = _online});

  final int farePerMinute;
  final bool Function() isOffline;

  @override
  Future<Result<Bike?, Failure>> find(BikeNumber number) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (isOffline()) return const Failed(Failure.unreachable);
    if (number.text.endsWith('0')) return const Ok(null);
    return Ok(Bike(number, batteryPercent: 90, farePerMinute: farePerMinute));
  }

  static bool _online() => false;
}
