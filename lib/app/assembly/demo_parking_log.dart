import 'package:flutter_riverpod/misc.dart';
import 'package:return_assistant/features/parking_log/application/parking_log_parts.dart';
import 'package:return_assistant/features/parking_log/infrastructure/fake/memory_parking_log.dart';

/// 웹 데모의 주차 기록. 돌려준 목록을 계속 쓰는 동안만 메모리에 남는다.
List<Override> demoParkingLog() => [
  parkingLogRepositoryProvider.overrideWithValue(MemoryParkingLog()),
];
