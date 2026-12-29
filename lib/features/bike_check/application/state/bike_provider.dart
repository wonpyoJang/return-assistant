import 'package:return_assistant/core/connection/connection.dart';
import 'package:return_assistant/core/result.dart';
import 'package:riverpod/riverpod.dart';

import '../../domain/entity/bike.dart';
import '../../domain/value_object/bike_number.dart';
import '../bike_check_parts.dart';

/// 화면을 닫으면 버린다. 같은 자전거를 다시 찍어도 새로 물어야, 그사이 남이
/// 빌린 자전거를 보여 주지 않는다.
final bikeProvider = FutureProvider.autoDispose
    .family<Result<Bike?, Failure>, BikeNumber>(
      (ref, number) => ref.askUntilAnswered(
        () => ref.watch(bikeServerProvider).find(number),
      ),
    );
