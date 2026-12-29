import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/return/infrastructure/fake/fake_world.dart';

/// 대여는 진짜가 없어 「새로 타기」까지 가짜가 맡는다.
final fakeRideProvider = Provider((_) => FakeServer());

/// 자전거 확인에서 보인 요금이 주행 화면의 요금과 다르면 안 된다.
final fakeFarePerMinute = FakeServer.fareRule.perMinute;
