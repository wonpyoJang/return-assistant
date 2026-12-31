import 'package:riverpod/riverpod.dart';

import '../domain/interface/port/bike_server.dart';

/// 자전거 확인이 쓰는 의존성. 진짜와 가짜 가운데 무엇을 쓸지는 `lib/app/`이
/// 정한다.
final bikeServerProvider = Provider<BikeServer>(
  (_) => throw StateError('bikeServerProvider에 부품을 넣어야 한다'),
);
