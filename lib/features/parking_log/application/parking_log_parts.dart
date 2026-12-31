import 'package:riverpod/riverpod.dart';

import '../domain/interface/repository/parking_log_repository.dart';

/// 주차 기록이 쓰는 의존성. 어디에 남길지는 `lib/app/`이 정한다.
final parkingLogRepositoryProvider = Provider<ParkingLogRepository>(
  (_) => throw StateError('parkingLogRepositoryProvider에 부품을 넣어야 한다'),
);
