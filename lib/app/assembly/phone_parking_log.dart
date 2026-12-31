import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../core/database_client.dart';
import '../../features/parking_log/application/parking_log_parts.dart';
import '../../features/parking_log/infrastructure/device/device_parking_log.dart';
import '../../features/parking_log/infrastructure/device/parking_log_client.dart';

final parkingDatabaseProvider = Provider(
  (_) => DatabaseClient(
    ParkingLogClient.file,
    versions: ParkingLogClient.versions,
  ),
);

/// 휴대폰 앱의 주차 기록. 휴대폰의 데이터베이스에 남긴다.
final phoneParkingLog = <Override>[
  parkingLogRepositoryProvider.overrideWith(
    (ref) =>
        DeviceParkingLog(ParkingLogClient(ref.watch(parkingDatabaseProvider))),
  ),
];
