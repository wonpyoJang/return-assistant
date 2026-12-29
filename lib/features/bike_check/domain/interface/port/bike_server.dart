import 'package:return_assistant/core/result.dart';

import '../../entity/bike.dart';
import '../../value_object/bike_number.dart';

abstract interface class BikeServer {
  /// 없는 번호이거나 지금 빌릴 수 없으면 null이다. 까닭은 묻지 않는다.
  Future<Result<Bike?, Failure>> find(BikeNumber number);
}
