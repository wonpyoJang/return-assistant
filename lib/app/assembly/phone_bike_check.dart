import 'package:flutter_riverpod/misc.dart';

import '../../features/bike_check/application/bike_check_parts.dart';
import '../../features/bike_check/infrastructure/fake/fake_bike_server.dart';
import '../fake_ride.dart';

/// 자전거 확인. 대여 서버가 없어 휴대폰 앱과 웹 데모 모두 가짜가 답한다.
final phoneBikeCheck = <Override>[
  bikeServerProvider.overrideWith(
    (ref) => FakeBikeServer(
      farePerMinute: fakeFarePerMinute,
      isOffline: ref.watch(isOfflineProvider),
    ),
  ),
];
