import 'package:return_assistant/core/result.dart';

import '../../entity/return_place.dart';

/// 가까운 곳을 먼저 준다.
abstract interface class PlaceServer {
  Future<Result<List<ReturnPlace>, Failure>> near({required int limit});

  /// 맞는 곳이 없으면 빈 목록이다.
  Future<Result<List<ReturnPlace>, Failure>> search(String word);
}
